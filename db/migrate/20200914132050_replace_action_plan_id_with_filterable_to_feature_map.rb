# frozen_string_literal: true

class ReplaceActionPlanIdWithFilterableToFeatureMap < ActiveRecord::Migration[6.0]
  class FeatureMap < ApplicationRecord; end

  def up
    add_reference :feature_maps, :filterable, polymorphic: true, index: true
    FeatureMap.reset_column_information
    FeatureMap.all.find_each do |mapping|
      mapping.update filterable_type: "ActionPlan", filterable_id: mapping.action_plan_id if mapping.action_plan_id
    end

    remove_column :feature_maps, :action_plan_id
  end

  def down
    add_column :feature_maps, :action_plan_id, :integer
    FeatureMap.reset_column_information
    FeatureMap.where(filterable_type: "ActionPlan").all.find_each do |mapping|
      mapping.update action_plan_id: mapping.filterable_id
    end
    remove_reference :feature_maps, :filterable, polymorphic: true, index: true
  end
end
