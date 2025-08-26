# frozen_string_literal: true

class AddTypeToFeaturePublicDisplays < ActiveRecord::Migration[7.1]
  def change
    add_column :feature_public_displays, :feature_type, :string
    add_column :feature_public_displays, :null_value, :string
  end
end
