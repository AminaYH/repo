# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_configurations
#
#  id                             :integer          not null, primary key
#  feature_type                   :string           not null
#  feature_id                     :integer          not null
#  criticality                    :integer
#  hazard_limitation              :jsonb
#  affected_population            :integer
#  affected_population_attributes :jsonb
#  repair_cost                    :integer
#  repair_delay                   :interval
#  organigram                     :jsonb
#  comments                       :text
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  label                          :string
#
# Indexes
#
#  by_feature                               (feature_type,feature_id) UNIQUE
#  index_feature_configurations_on_feature  (feature_type,feature_id)
#

require "rails_helper"

RSpec.describe FeatureConfiguration, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
