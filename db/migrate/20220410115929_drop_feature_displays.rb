# frozen_string_literal: true

class DropFeatureDisplays < ActiveRecord::Migration[6.0]
  def change
    drop_table :feature_displays, if_exists: true, force: :cascade
  end
end
