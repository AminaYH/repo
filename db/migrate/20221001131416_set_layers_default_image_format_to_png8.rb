# frozen_string_literal: true

class SetLayersDefaultImageFormatToPng8 < ActiveRecord::Migration[6.0]
  def change
    change_column_default :layers, :format, from: "image/png", to: "image/png8"
    Layer.all.find_each { |layer| layer.update format: "image/png8" }
  end
end
