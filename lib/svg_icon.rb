# frozen_string_literal: true

# The SvgIcon module manage access to SVG icons
module SvgIcon
  # The default icon name
  # @return [String] The default icon name
  DEFAULT_ICON = "map-marked"

  # Raised when the icon is not found
  # @return [IconNotFound] The error
  class IconNotFound < StandardError; end

  # @return [String] The path to font-awesome svg icons
  FONT_AWESOME_SVG_PATH = Rails.root.join "node_modules/@fortawesome/fontawesome-free/svgs"

  # The icon svg content
  # @return [String] The svg content
  def self.icon_svg_content icon_name
    File.read icon_svg_file_path(icon_name)
  end

  # The font-awesome icon path
  # @return [String] The path
  def self.icon_svg_file_path icon_name
    return font_awesome_icon_path icon_name if exists? icon_name

    fail IconNotFound, "Icon #{icon_name.inspect} not found."
  end

  # Check if the icon exists
  # @return [Boolean] True if the icon exists
  # @example
  #  SvgIcon.exists? 'fa-circle' # => true
  def self.exists? icon_name
    File.exist? font_awesome_icon_path(icon_name)
  end

  # The list of all icons
  # @return [Array<String>] The list of all icons
  # @example
  # SvgIcon.all # => ['fa-circle', 'fa-square']
  def self.all
    Dir.glob("#{FONT_AWESOME_SVG_PATH}/{regular,solid,brand}/*.svg").map do |path|
      path.split("/").last.split(".").first
    end
  end

  def self.delete_icon_width_and_height
    icon_svg_content.gsub(/width=".*?"/, "").gsub(/height=".*?"/, "")
  end

  # The font-awesome icon path
  # @return [String] The path
  # @example
  # SvgIcon.font_awesome_icon_path 'fa-circle' # => '/path/to/fontawesome/svgs/fa-circle.svg'
  def self.font_awesome_icon_path icon_name
    icon_basename, icon_type = extract_icon_name_and_type icon_name
    "#{FONT_AWESOME_SVG_PATH}/#{icon_type}/#{icon_basename}.svg"
  end

  # Extracts the icon name and type from the icon name
  # @param [String] icon_name The icon name
  # @return [Array<String>] The icon name and type
  # @example
  #  extract_icon_name_and_type('fa-circle') # => ['fa-circle', 'fa']
  def self.extract_icon_name_and_type icon_full_name = "question"
    icon_type_result = (icon_full_name || "question").match(/(.*)-(regular|solid|brand)/)
    if icon_type_result
      icon_type_result.captures
    else
      Rails.logger.debug "Icon type not found for #{icon_full_name.inspect}. Using solid."
      [icon_full_name, "solid"]
    end
  end

  def self.default_path
    icon_svg_file_path DEFAULT_ICON
  end

  def self.default_icon_content
    icon_svg_content DEFAULT_ICON
  end
end
