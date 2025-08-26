# frozen_string_literal: true

class IndexFeatureResultsSearch < ActiveRecord::Migration[6.0]
  def change
    # =~ 1 minute for 5 million records
    execute <<~SQL
      SET statement_timeout = '5min';
    SQL
    add_index :feature_results,
              %i[estimated_by_type estimated_by_id feature_type evaluated_by_type evaluated_by_id id],
              name: "index_feature_results_search"
    execute <<~SQL
      SET statement_timeout = DEFAULT;
    SQL
  end
end
