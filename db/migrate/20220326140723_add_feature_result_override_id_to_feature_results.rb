# frozen_string_literal: true

class AddFeatureResultOverrideIdToFeatureResults < ActiveRecord::Migration[6.0]
  def change
    add_reference :feature_results,
                  :feature_result_override,
                  null: true,
                  foreign_key: true,
                  index: true,
                  on_delete: :cascade,
                  on_update: :cascade
  end
end
