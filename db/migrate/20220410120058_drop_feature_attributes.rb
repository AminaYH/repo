# frozen_string_literal: true

class DropFeatureAttributes < ActiveRecord::Migration[6.0]
  def change
    drop_table :feature_attributes, if_exists: true
  end
end
