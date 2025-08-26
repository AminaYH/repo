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

require "rails_helper"

RSpec.describe ActionPlanTrigger, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
