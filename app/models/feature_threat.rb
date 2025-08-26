# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_threats
#
#  id              :integer          not null, primary key
#  feature_type    :string           not null
#  feature_id      :integer          not null
#  reparation_cost :float
#  time_for_repair :interval
#  image_impact    :integer
#  impact          :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  scenario_id     :integer
#
# Indexes
#
#  index_feature_threats_on_feature      (feature_type,feature_id)
#  index_feature_threats_on_scenario_id  (scenario_id)
#

class FeatureThreat < ApplicationRecord
  belongs_to :feature, polymorphic: true, inverse_of: :threats
  belongs_to :scenario, class_name: "Layer"

  scope :with_configurations,
        lambda {
          joins(
            %(LEFT JOIN feature_configurations
                    ON feature_configurations.feature_type=feature_threats.feature_type
                    AND feature_configurations.feature_id=feature_threats.feature_id)
          )
            .select("feature_threats.*, feature_configurations.hazard_limitation")
        }
end
