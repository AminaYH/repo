# frozen_string_literal: true

class AddLabelFormatToLayers < ActiveRecord::Migration[7.1]
  def change
    add_column :layers, :label_format, :string
  end
end
