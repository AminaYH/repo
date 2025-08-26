# frozen_string_literal: true

class AddSearchableToFeaturePublicDisplays < ActiveRecord::Migration[7.1]
  def change
    add_column :feature_public_displays, :searchable, :boolean
  end
end
