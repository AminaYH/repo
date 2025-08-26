# frozen_string_literal: true

class AddEvaluatedByToFeatureValues < ActiveRecord::Migration[6.0]
  def change
    add_reference :feature_results, :evaluated_by, polymorphic: true, null: false
  end
end
