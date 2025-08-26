# frozen_string_literal: true

class CreateFeatureDependencyConfigs < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_dependency_configs do |t|
      t.references :layer, null: false, foreign_key: true
      t.references :dependency, null: false, foreign_key: {to_table: :layers}

      t.timestamps
    end
  end
end
