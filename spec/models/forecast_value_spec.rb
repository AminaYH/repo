# frozen_string_literal: true
# == Schema Information
#
# Table name: forecast_values
#
#  id                   :integer          not null, primary key
#  value                :float            not null
#  occurs_at            :datetime         not null
#  feature_type         :string           not null
#  feature_id           :integer          not null
#  attribute_name       :string           not null
#  forecast_bulletin_id :integer          not null
#  time_interval        :integer          not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  human_readable_value :string(255)
#
# Indexes
#
#  index_forecast_values_on_feature_type_and_feature_id  (feature_type,feature_id)
#  index_forecast_values_on_forecast_bulletin_id         (forecast_bulletin_id)
#

require "rails_helper"
