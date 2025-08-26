# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_result_overrides
#
#  id                                                        :bigint           not null, primary key
#  details(Details of the feature state)                     :jsonb            not null
#  is_functional(Is the feature functional)                :boolean          default(FALSE), not null
#  overridden_by_type                                        :string           not null
#  created_at                                                :datetime         not null
#  updated_at                                                :datetime         not null
#  overridden_by_id(Thing that overrides the feature result) :integer          not null
#
# Indexes
#
#  index_feature_result_overrides_on_overridden_by  (overridden_by_type,overridden_by_id)
#
require "rails_helper"
