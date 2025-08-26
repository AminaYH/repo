# frozen_string_literal: true

class UpdateOverrideDetailsDefaultFormat < ActiveRecord::Migration[7.0]
  def change
    change_column_default :feature_result_overrides, :details, from: "{}", to: {}
  end
end
