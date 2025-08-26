# frozen_string_literal: true

# == Schema Information
#
# Table name: feature_results
#
#  id                                     :bigint           not null, primary key
#  details(Details of the feature result) :jsonb            not null
#  estimated_by_type                      :string           not null
#  evaluated_attribute                    :string
#  evaluated_by_type                      :string           not null
#  feature_type                           :string           not null
#  is_functional                          :boolean          not null
#  value_at                               :datetime         not null
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  estimated_by_id                        :bigint           not null
#  evaluated_by_id                        :bigint           not null
#  feature_id                             :bigint           not null
#  feature_result_override_id             :bigint
#  result_registering_id                  :bigint
#
# Indexes
#
#  index_feature_results_on_estimated_by_type_and_estimated_by_id  (estimated_by_type,estimated_by_id)
#  index_feature_results_on_evaluated_by_type_and_evaluated_by_id  (evaluated_by_type,evaluated_by_id)
#  index_feature_results_on_feature_result_override_id             (feature_result_override_id)
#  index_feature_results_on_feature_type_and_feature_id            (feature_type,feature_id)
#  index_feature_results_on_result_registering_id                  (result_registering_id)
#  index_feature_results_search                                    (estimated_by_type,estimated_by_id,feature_type,evaluated_by_type,evaluated_by_id,id)
#
# Foreign Keys
#
#  fk_rails_...  (feature_result_override_id => feature_result_overrides.id)
#  fk_rails_...  (result_registering_id => result_registerings.id)
#

##
# Represents a feature state, evaluated based on forecasts and action plans.
# This results is created by the service "Dependencies" after calculation.
# Geoserver uses it to generate layer images.
class FeatureResult < ApplicationRecord
  belongs_to :feature, polymorphic: true
  belongs_to :estimated_by, polymorphic: true
  belongs_to :evaluated_by, polymorphic: true
  belongs_to :result_registering, optional: true
  belongs_to :override, class_name: "FeatureResultOverride", optional: true, foreign_key: :feature_result_override_id
  has_many :events, as: :eventable, dependent: :destroy, inverse_of: :eventable
  validates :value_at, presence: true
  validates :is_functional, inclusion: {in: [true, false]}
  attr_accessor :evaluator_uuid, :unoverridden_by, :overriden_by

  before_validation :set_evaluated_by, if: proc { |result| result.evaluator_uuid.present? }

  after_update :create_override_event,
               if: proc { |result| result.override_previously_changed? && result.override.present? }
  before_update :create_unoverride_event, if: proc { |result| result.override_changed? && result.override.blank? }

  def self.normalize_and_insert_all! results
    return if results.blank?

    FeatureResult.insert_all!(results.map { |result| normalize_result result })
  end

  def self.normalize_result result
    now = Time.zone.now
    result.each_key do |attr|
      result.delete attr if FeatureResult.attribute_names.map(&:to_sym).exclude?(attr.to_sym)
    end
    result.merge created_at: now, updated_at: now
  end

  # Returns the timespan of the feature result.
  # @return [Integer] the number of hours between the feature result and its forecast bulletin
  def timespan
    return if is_functional

    (value_at - estimated_by.issued_at).to_i / 1.hour
  end

  def unoverride! options = {unoverridden_by: nil}
    fail OverrideNotFoundError, "FeatureResult#unoverride!: FeatureResult is not overridden" if override.blank?

    if options[:unoverridden_by].blank?
      fail OverriderMissingError, "FeatureResult#unoverride!: unoverridden_by is required"
    end

    update! override: nil, unoverridden_by: options[:unoverridden_by]
  end

  private_class_method :normalize_result

  private

  def set_evaluated_by
    return if evaluator_uuid.blank?

    self.evaluated_by = LayerFeatureEvaluator.find_by uuid: evaluator_uuid
  end

  def overridden_status
    return if override.blank?

    override.is_functional ? "functional" : "dysfunctional"
  end

  def overridden_status_previously_was
    FeatureResultOverride.find(feature_result_override_id_previously_was).is_functional ? "functional" : "dysfunctional"
  rescue ActiveRecord::RecordNotFound
    Rails.logger.warn "FeatureResult#status: FeatureResultOverride with id #{feature_result_override_id_was} not found"
    nil
  end

  def status
    if override.present?
      overridden_status
    else
      is_functional ? "functional" : "dysfunctional"
    end
  end

  def create_override_event
    Event::FeatureResultOverride.create!(
      eventable: self,
      created_by: overriden_by || override.overridden_by,
      action: override.present? ? "overridden" : "unoverridden",
      details: {
        is_functional: override.is_functional,
        was_functional: is_functional,
        new_status_timespan: override.timespan,
        old_status_timespan: timespan,
        feature_type_name: feature.layer.name,
        feature_name: feature.identifier,
        feature_id: feature.id
      },
      forecast_bulletin_id: estimated_by.id,
      organisation: estimated_by.forecastable_model.organisation
    )
  end

  def create_unoverride_event
    old_override = FeatureResultOverride.find feature_result_override_id_was

    Event::FeatureResultOverride.create!(
      eventable: self,
      created_by: unoverridden_by,
      action: "unoverridden",
      details: {
        is_functional:,
        was_functional: old_override.is_functional,
        new_status_timespan: timespan,
        old_status_timespan: old_override.timespan,
        feature_type_name: feature.layer.name,
        feature_name: feature.identifier,
        feature_id: feature.id
      },
      forecast_bulletin: estimated_by,
      organisation: estimated_by.forecastable_model.organisation
    )
  end

  class OverrideNotFoundError < StandardError
  end

  class OverriderMissingError < StandardError
  end
end
