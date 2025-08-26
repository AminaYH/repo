# frozen_string_literal: true

class AddFeatureClassNameToLayers < ActiveRecord::Migration[6.0]
  def change
    add_column :layers, :feature_class_name, :string
  end
end
