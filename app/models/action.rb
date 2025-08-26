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

class Action < ApplicationRecord
  belongs_to :action_plan
  default_scope { order action_plan_id: :asc, position: :asc }

  before_create :set_asset
  before_create :set_contact

  def type
    action_type
  end

  private

  def set_asset
    return unless specifications["asset"].is_a? String

    asset = Asset.create asset_type: specifications["asset"], organisation: action_plan.organisation
    specifications["asset"] = asset.id
  end

  def set_contact
    return unless specifications["contact"].is_a? String

    contact = Contact.create title: specifications["contact"], organisation: action_plan.organisation
    specifications["contact"] = contact.id
  end
end
