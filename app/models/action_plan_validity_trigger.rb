# == Schema Information
#
# Table name: action_plan_validity_triggers
#
#  id             :bigint           not null, primary key
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  action_plan_id :bigint           not null
#  layer_id       :bigint           not null
#
# Indexes
#
#  index_action_plan_validity_triggers_on_action_plan_id  (action_plan_id)
#  index_action_plan_validity_triggers_on_layer_id        (layer_id)
#  index_action_plan_validity_triggers_on_plan_and_layer  (action_plan_id,layer_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (action_plan_id => action_plans.id)
#  fk_rails_...  (layer_id => layers.id)
#
class ActionPlanValidityTrigger < ApplicationRecord
  belongs_to :action_plan
  belongs_to :layer
  validate :trigger_is_scenario_validation

  def trigger_is_scenario_validation
    return if layer.layer_type == LayerType.scenario

    errors.add :base, "Triggering layer must be a scenario"
  end
end
