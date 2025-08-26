# frozen_string_literal: true

class CreateFeatureResultOverrides < ActiveRecord::Migration[6.0]
  def change
    create_table :feature_result_overrides do |t|
      t.boolean :is_functional, null: false, default: false, comment: "Is the feature functional"
      t.jsonb :details, null: false, default: "{}", comment: "Details of the feature state"
      t.references :overridden_by,
                   null: false,
                   polymorphic: true,
                   on_delete: :cascade,
                   on_update: :cascade,
                   comment: "Thing that overrides the feature result",
                   index: {name: "index_feature_result_overrides_on_overridden_by"}

      t.timestamps
    end
  end
end
