# frozen_string_literal: true
# == Schema Information
#
# Table name: layer_action_plans
#
#  id             :integer          not null, primary key
#  action_plan_id :integer          not null
#  layer_id       :integer
#  filter         :jsonb
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
# Indexes
#
#  index_layer_action_plans_on_action_plan_id  (action_plan_id)
#  index_layer_action_plans_on_layer_id        (layer_id)
#

class LayerActionPlan < ApplicationRecord
  belongs_to :action_plan
  belongs_to :layer, optional: true
end
