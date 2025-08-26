# frozen_string_literal: true

# == Schema Information
#
# Table name: result_registerings
#
#  id                         :bigint           not null, primary key
#  completed_at               :datetime
#  elapsed_time               :integer
#  started_at                 :datetime
#  status                     :string           default("pending")
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  forecast_bulletin_id       :bigint           not null
#  layer_feature_evaluator_id :bigint           not null
#
# Indexes
#
#  index_result_registerings_on_forecast_bulletin_id        (forecast_bulletin_id)
#  index_result_registerings_on_layer_feature_evaluator_id  (layer_feature_evaluator_id)
#
# Foreign Keys
#
#  fk_rails_...  (forecast_bulletin_id => forecast_bulletins.id)
#  fk_rails_...  (layer_feature_evaluator_id => layer_feature_evaluators.id)
#
require "rails_helper"

RSpec.describe ResultRegistering, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
