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

require "rails_helper"

RSpec.describe FeatureThreat, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
