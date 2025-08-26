# frozen_string_literal: true
# == Schema Information
#
# Table name: layer_feature_evaluators
#
#  id                    :integer          not null, primary key
#  type                  :string           not null
#  feature_variable_id   :integer
#  uuid                  :uuid             not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  config                :jsonb
#  forecastable_model_id :integer
#
# Indexes
#
#  index_layer_feature_evaluators_on_feature_variable_id    (feature_variable_id)
#  index_layer_feature_evaluators_on_forecastable_model_id  (forecastable_model_id)
#

require "rails_helper"

RSpec.describe LayerFeatureEvaluator, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
