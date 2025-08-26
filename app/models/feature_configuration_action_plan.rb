# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_configuration_action_plans
#
#  id                       :integer          not null, primary key
#  action_plan_id           :integer          not null
#  feature_configuration_id :integer          not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  idx_on_feature_configuration_id_7629fa2541                  (feature_configuration_id)
#  index_feature_configuration_action_plans_on_action_plan_id  (action_plan_id)
#

class FeatureConfigurationActionPlan < ApplicationRecord
  belongs_to :feature_configuration
  belongs_to :action_plan
  delegate :feature, to: :feature_configuration
end
