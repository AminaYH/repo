# frozen_string_literal: true

class AddResultRegisteringToFeatureResults < ActiveRecord::Migration[6.0]
  def change
    add_reference :feature_results, :result_registering, foreign_key: true
  end
end
