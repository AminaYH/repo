# frozen_string_literal: true

class CreateRequirements < ActiveRecord::Migration[6.0]
  def change
    create_table :requirements do |t|
      t.references :feature_dependency_config, null: false, foreign_key: true
      t.string :feature_attribute, null: false
      t.string :feature_result, null: false
      t.string :comparator, null: false
      t.string :dependency_attribute, null: false

      t.timestamps
    end
  end
end
