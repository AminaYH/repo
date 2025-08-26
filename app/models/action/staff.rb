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
  class Staff < Action
    jsonb_accessor :specifications, skills: [:string, {array: true, default: []}], time_involved: :interval
  end
end
