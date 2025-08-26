# frozen_string_literal: true

class AddDetailsToFeatureResults < ActiveRecord::Migration[6.0]
  def change
    add_column :feature_results,
               :details,
               :jsonb,
               default: {},
               null: false,
               after: :is_functional,
               comment: "Details of the feature result"
  end
end
