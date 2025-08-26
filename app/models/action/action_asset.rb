# frozen_string_literal: true
# == Schema Information
#
# Table name: actions
#
#  id             :integer          not null, primary key
#  action_plan_id :integer          not null
#  title          :string
#  specifications :jsonb
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  action_type    :string
#  position       :integer
#  crisis_cells   :jsonb
#
# Indexes
#
#  index_actions_on_action_plan_id  (action_plan_id)
#

class Action
  class ActionAsset < Action
    jsonb_accessor :specifications, asset_type: :string, time_efficient: :interval, hazard_limitation: :jsonb
  end
end
