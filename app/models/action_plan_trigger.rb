# frozen_string_literal: true
# == Schema Information
#
# Table name: action_plan_triggers
#
#  id             :integer          not null, primary key
#  action_plan_id :integer          not null
#  layer_id       :integer          not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
# Indexes
#
#  index_action_plan_triggers_on_action_plan_id  (action_plan_id)
#  index_action_plan_triggers_on_layer_id        (layer_id)
#

class ActionPlanTrigger < ApplicationRecord
  belongs_to :action_plan
  belongs_to :layer
  validate :trigger_is_scenario_validation

  private

  def trigger_is_scenario_validation
    return if layer.layer_type == LayerType.scenario

    errors.add :base, "Triggering layer must be a scenario"
  end
end
