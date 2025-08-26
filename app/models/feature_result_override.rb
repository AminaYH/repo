# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_result_overrides
#
#  id                                                        :bigint           not null, primary key
#  details(Details of the feature state)                     :jsonb            not null
#  is_functional(Is the feature functional)                 :boolean          default(FALSE), not null
#  overridden_by_type                                        :string           not null
#  created_at                                                :datetime         not null
#  updated_at                                                :datetime         not null
#  overridden_by_id(Thing that overrides the feature result) :integer          not null
#
# Indexes
#
#  index_feature_result_overrides_on_overridden_by  (overridden_by_type,overridden_by_id)
#
class FeatureResultOverride < ApplicationRecord
  belongs_to :overridden_by, polymorphic: true
  has_one :feature_result, inverse_of: :override, dependent: :nullify
  validates :is_functional, inclusion: {in: [true, false]}

  # mark details as jsonb
  store_accessor :details

  delegate :feature, to: :feature_result

  has_many :events, as: :eventable, dependent: :destroy, inverse_of: :eventable

  # Update the given SQL SELECT query part to include the feature result override in the first place.
  # @param [String] select_part SQL SELECT query part
  # @return [String] the updated SQL SELECT query part
  def self.override_select_query_part select_part
    select_part.gsub(
      /"?feature_results"?."?details"?->>(\S+)/,
      'COALESCE("feature_result_overrides"."details"->>\1, "feature_results"."details"->>\1)'
    )
  end

  # @return [Integer] the number of hours between the feature result and its forecast bulletin
  def timespan
    return if is_functional

    0
  end
end
