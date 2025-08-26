# frozen_string_literal: true
# == Schema Information
#
# Table name: forecastable_model_entries
#
#  id                    :integer          not null, primary key
#  name                  :string           not null
#  forecastable_model_id :integer          not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_forecastable_model_entries_on_forecastable_model_id  (forecastable_model_id)
#

require "rails_helper"
