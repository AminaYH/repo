# frozen_string_literal: true

require "svg_icon"

class ChangeIconNameToLayerStyles < ActiveRecord::Migration[7.0]
  def up
    Layer.all.find_each do |layer|
      next if layer.icon_name.blank?

      icon_path = SvgIcon.icon_svg_file_path layer.icon_name
      layer.icon.attach io: File.open(icon_path, "r"), filename: File.basename(icon_path, ".*")
    rescue SvgIcon::IconNotFound => error
      Rails.logger.warn error.message
    end

    remove_column :layers, :icon_name, :string
  end

  def down
    add_column :layers, :icon_name, :string

    Layer.all.find_each do |layer|
      next if layer.icon.blank?

      layer.icon_name = File.basename layer.icon.blob.filename.to_s, ".svg"
      layer.save!

      layer.icon.purge_later
    end
  end
end
