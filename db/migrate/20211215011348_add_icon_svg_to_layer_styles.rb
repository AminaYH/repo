# frozen_string_literal: true

class AddIconSvgToLayerStyles < ActiveRecord::Migration[6.0]
  def change
    add_column :layer_styles, :icons, :jsonb, default: {}
  end
end
