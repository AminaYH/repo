# frozen_string_literal: true
# == Schema Information
#
# Table name: result_registering_logs
#
#  id                    :integer          not null, primary key
#  result_registering_id :integer          not null
#  feature_type          :string
#  feature_id            :integer
#  level                 :string
#  message               :string
#  details               :jsonb
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_result_registering_logs_on_feature_type_and_feature_id  (feature_type,feature_id)
#  index_result_registering_logs_on_result_registering_id        (result_registering_id)
#

require "rails_helper"

RSpec.describe ResultRegisteringLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
