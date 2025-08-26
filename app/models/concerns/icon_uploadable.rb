# frozen_string_literal: true

module IconUploadable
  extend ActiveSupport::Concern

  included do
    has_one_attached :icon, dependent: :destroy

    attr_accessor :fa_icon, # the font awesome icon name
                  :svg_icon # the uploaded SVG icon

    after_save_commit :set_svg_icon!, if: :icon_settable?
    validate :fa_icon_exists, if: :fa_icon

    def icon_name
      icon.filename.to_s if icon.attached?
    end

    def icon_name= name
      return if name.blank?

      case name
        when /\.svg$/
          self.svg_icon = name
        else
          self.fa_icon = name
      end
    end

    # The content of the SVG icon as text
    def icon_svg_content
      @reloaded ||= false
      icon.attached? ? icon.download : nil
    rescue ActiveStorage::FileNotFoundError => error
      raise error if @reloaded

      Rails.logger.warn "Icon #{icon.filename} not found, reloading @reloaded=#{@reloaded}"
      reload
      @reloaded = true
      retry
    end

    # Returns true if the icon is an SVG icon or a font-awesome icon
    def icon_settable?
      svg_icon.present? || fa_icon.present?
    end

    private

    # Attaches the icon the resets the temporary attributes
    # @see reset_icon_set!
    def attach_icon! icon_path, filename = nil
      return if icon_path.blank?

      reset_icon_set!
      Rails.logger.debug "Attaching icon #{icon_path}"
      File.open icon_path do |icon_file|
        icon.attach io: icon_file, filename: filename || File.basename(icon_path)
      end
    end

    # Attaches the FontAwesome icon
    def set_fa_icon!
      return if fa_icon.blank?

      svg_path = SvgIcon.icon_svg_file_path fa_icon
      Rails.logger.debug "Attaching FontAwesome icon #{fa_icon} to #{svg_path}"
      attach_icon! svg_path
    end

    # Attaches the icon based on its type
    def set_svg_icon!
      if svg_icon.present?
        Rails.logger.debug "Writing SVG icon #{svg_icon}"
        self.icon = svg_icon
        reset_icon_set!

      elsif fa_icon.present?
        set_fa_icon!
      else
        Rails.logger.warn "No icon set for layer #{self}"
      end
    end

    # Resets the instance attributes that set the icon
    def reset_icon_set!
      self.svg_icon = nil
      self.fa_icon = nil
    end

    # Checks if the FontAwesome icon exists
    # @return [Boolean] True if the icon exists, false otherwise
    def fa_icon_exists
      return true if fa_icon.present? && SvgIcon.exists?(fa_icon)

      Rails.logger.warn "FontAwesome icon #{fa_icon} does not exist"
      Rails.logger.warn "Icon path: #{SvgIcon.icon_svg_file_path fa_icon}"
      errors.add :fa_icon, "must be a valid font awesome icon"
      false
    end
  end

  class IconNotFound < StandardError; end
end
