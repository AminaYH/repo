# frozen_string_literal: true
# == Schema Information
#
# Table name: forecast_bulletins
#
#  id                      :integer          not null, primary key
#  name                    :string
#  issued_at               :datetime         not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  forecast_alternative_id :integer
#  forecast_layer          :string
#  layers                  :jsonb
#
# Indexes
#
#  index_forecast_bulletins_on_forecast_alternative_id  (forecast_alternative_id)
#

class ForecastBulletin < ApplicationRecord
  NOT_SIGNIFICANT_ATTRIBUTES = %w[updated_at].freeze
  belongs_to :forecast_alternative
  has_many :events, as: :eventable, dependent: :destroy, inverse_of: :eventable, class_name: "Event::ForecastBulletin"

  has_many :forecast_values, dependent: :destroy, inverse_of: :forecast_bulletin
  has_many :feature_results, dependent: :delete_all, as: :estimated_by
  has_many :result_registerings, dependent: :destroy
  has_many :activities, dependent: :destroy, inverse_of: :forecast_bulletin, class_name: "Event"

  delegate :forecastable_model, to: :forecast_alternative
  delegate :layer_feature_evaluators, to: :forecastable_model
  delegate :organisation, to: :forecastable_model
  delegate :time_intervals, to: :forecast_alternative
  delegate :layer, to: :forecastable_model, allow_nil: true
  delegate :requirements, to: :forecastable_model, allow_nil: true
  delegate :features, to: :forecastable_model, allow_nil: true

  attr_accessor :ignore_graph_db

  validates :issued_at, presence: true
  validates :name, presence: true
  validates :forecast_alternative_id, uniqueness: {scope: %i[issued_at]}

  before_save :floor_issued_at!
  before_update :recalculate_value_occurs_at!
  after_save :evaluate_features!, unless: :ignore_graph_db
  after_save :refresh_tegola
  after_create { |bulletin| bulletin.__send__ :create_event, "created" } # rubocop:disable Style/SendWithLiteralMethodName
  after_update { |bulletin| bulletin.__send__ :create_event, "updated" } # rubocop:disable Style/SendWithLiteralMethodName
  after_destroy { |bulletin| bulletin.__send__ :create_event, "destroyed" } # rubocop:disable Style/SendWithLiteralMethodName

  accepts_nested_attributes_for :forecast_values,
                                allow_destroy: true,
                                reject_if: proc { |attributes|
                                  # Delete obsolete values
                                  attributes["_destroy"] = true if attributes["id"] && attributes["value"].blank?
                                  # Ignore empty new values
                                  [attributes["id"], attributes["value"]].all?(&:blank?)
                                }
  accepts_nested_attributes_for :feature_results
  attr_accessor :created_by

  # get latest emitted and completed forecast bulletin
  def self.last_completed
    ForecastBulletin.includes(:result_registerings, forecast_alternative: :forecastable_model)
                    .order(issued_at: "DESC", forecast_alternative_id: "DESC")
                    .find(&:evaluations_complete?)
  end

  # get last gorecast_bulletins for a givent date
  def self.current_forecast_alternatives
    latest = last_completed
    return [] unless latest

    ForecastBulletin.where issued_at: latest.issued_at
  end

  # @description: Invalidates the cache of the forecast bulletin alternative's layers.
  # This is needed when the feature results or their overrides are updated
  # in order to invalidate the cache of the layer's features.
  # @return [void]
  def self.invalidate_layer_cache!
    current_forecast_alternatives.each(&:invalidate_layer_cache!)
  end

  def dependent_features
    requirements.map(&:dependent_features).flatten
  end

  # The forecastable features
  def forecastable_features
    features || []
  end

  # @description: Notifies the user that the forecast bulletin has been updated
  def notify_completed!
    content = ActionController::Base.new.view_context.render(
      "forecast_bulletins/forecast_bulletin",
      forecast_bulletin: self
    )
    ForecastBulletinChannel.broadcast_to self, JSON.parse(content)
  end

  # @description: Returns the result registerings currently active for this forecast bulletin
  # @return [ResultRegistering[]] The result registerings
  def active_result_registerings
    result_registerings.filter(&:active?)
  end

  # @description: Returns the missing evaluations for this forecast bulletin
  # @return [LayerFeatureEvaluator[]] The missing evaluations
  def missing_evaluations
    Rails.cache.fetch missing_evaluations_cache_key do
      Rails.logger.warn "Cache miss for #{missing_evaluations_cache_key}"
      layer_feature_evaluators.filter do |evaluator|
        last_registering = result_registerings.where(layer_feature_evaluator: evaluator).last
        completed = last_registering.try :completed?
        !completed
      end
    end
  end

  def missing_evaluations_cache_key
    "forecast_missing_evaluations_#{id}"
  end

  def invalidate_missing_evaluations_cache
    Rails.logger.debug "Invalidating cache for #{missing_evaluations_cache_key}"
    Rails.cache.delete missing_evaluations_cache_key
  end

  # @description: Returns true if all evaluations are done
  # @return [Boolean] True if all evaluations are done
  def evaluations_complete?
    missing_evaluations.empty?
  end

  # @description: Returns the date of completion of the last evaluation for this forecast bulletin
  # @return [DateTime] The date of completion of the last evaluation
  # @return [nil] If no evaluation has been completed
  def evaluations_completed_at
    return if missing_evaluations.any?

    last_completed_evaluation&.completed_at
  end

  # @description: Returns the last completed evaluation for this forecast bulletin
  # @return [ResultRegistering] The last completed evaluation
  # @return [nil] If no evaluation has been completed
  def last_completed_evaluation evaluator = nil
    evaluators = evaluator ? [evaluator] : layer_feature_evaluators
    result_registerings.where(layer_feature_evaluator: evaluators)
                       .where.not(completed_at: nil)
                       .order(:completed_at)
                       .last
  end

  # @description: Returns the last completed evaluation for this forecast bulletin
  # @return [ResultRegistering] The last completed evaluation
  # @return [nil] If no evaluation has been completed
  def last_evaluation evaluator = nil
    evaluators = evaluator ? [evaluator] : layer_feature_evaluators
    result_registerings.where(layer_feature_evaluator: evaluators).last
  end

  # @description: Invalidates the cache of the forecast bulletin's layers.
  # This is needed when the feature results or their overrides are updated
  # in order to invalidate the cache of the layer's features.
  # @return [void]
  def invalidate_layer_cache!
    result_registerings.where(layer_feature_evaluator: layer_feature_evaluators)
                       .where.not(completed_at: nil)
                       .order(:completed_at).last
                       &.update(completed_at: Time.zone.now)
  end

  def update_cache! layer_id, feature_id, override_functional, delete = false
    organisation.maps.each do |map|
      cache_key = "forecast_bulletin_impacts_#{id}_#{result_registerings.last.id}_#{map.id}"

      results = Rails.cache.read cache_key
      next unless results

      if results[layer_id].nil?
        affected_layer = organisation.layers.find layer_id
        layer_id = if map.layers.include? affected_layer.parent
                     affected_layer.parent.id
                   elsif affected_layer.children_layers.where(id: map.layers.stake.map(&:id)).any?
                     affected_layer.children_layers.where(id: map.layers.stake.map(&:id)).first.id
                   else
                     next
                   end
      end

      results[layer_id][feature_id] = if delete
                                        results[layer_id][feature_id][1]
                                      else
                                        [override_functional, results[layer_id][feature_id]]
                                      end

      Rails.cache.write cache_key, results, expires_in: 30.days
    end
  end

  # @description: Evaluates the features state based on the forecast bulletin
  # @return [void]
  def evaluate_features!
    Rails.logger.info "Evaluating features for #{self}"
    forecastable_model&.evaluate_features! self
  end

  #
  # Finds or initializes forecast values for the given feature
  #
  # @param [FeatureClass] feature The feature
  #
  # @return [ForecastValue[]] The forecast values
  #
  def forecast_values_for feature
    unless feature.is_a?(FeatureClass) || feature.is_a?(OpenStruct)
      fail ArgumentError,
           "feature must be a Feature, got #{feature.class},\
which has parents #{feature.class.ancestors}"
    end

    time_intervals.map { |interval| find_or_initialize_forecast_value_at_time_interval feature, interval }
  end

  #
  # Finds or initializes forecast values for the given feature
  #
  # @param [TimeInterval] time_interval The time interval
  # @param [Feature] feature The feature
  #
  # @return [ForecastValue] The forecast value
  #
  def find_or_initialize_forecast_value_at_time_interval feature, time_interval
    interval = Integer time_interval.from
    feature_id = feature.id
    if forecast_values.loaded?
      interval_forecast_value = forecast_values.find do |forecast_value|
        forecast_value.time_interval == interval && forecast_value.feature_type == feature.type && forecast_value.feature_id == feature_id
      end
      return interval_forecast_value if interval_forecast_value.present?
    end
    forecast_values.where(
      feature_id:,
      time_interval: interval
    )
                   .first_or_initialize(feature_id:,
                                        time_interval: interval)
  end

  def existing_alternatives
    forecastable_model.forecast_bulletins.joins(:forecast_alternative)
                      .includes([:forecast_alternative])
                      .where(issued_at:)
                      .where.not(id:)
                      .map(&:forecast_alternative)
                      .uniq
                      .flatten
  end

  # Human readable feature name
  def feature_variable_name
    forecastable_model.attribute_name
  end

  # Clears the dynamic layers cache
  # @param [Boolean] force_sync If true, the cache is cleared synchronously
  def clear_layer_cache! cache_date_key, options = {force_sync: false}
    if options[:force_sync]
      ForecastBulletinCacheCleanerJob.perform_now self, cache_date_key
    else
      ForecastBulletinCacheCleanerJob.perform_later self, cache_date_key
    end
  end

  def tegola_map interval = nil
    return unless forecast_layer

    return "#{organisation.workspace}-forecast-#{id}-#{interval}-features" if interval

    "#{organisation.workspace}-forecast-#{id}-features"
  end

  def forecast_layer_path interval = nil
    return unless forecast_layer

    "#{tegola_map interval}/#{forecast_layer}"
  end

  def forecast_layer_name interval = nil
    return unless forecast_layer

    return "#{forecast_layer}-#{interval}" if interval

    forecast_layer
  end

  private

  def refresh_tegola
    # LayerManager.refresh_tegola_forecast organisation.workspace
  end

  # Floors the issued_at date to the nearest second
  # This is needed to group forecast bulletins by issued_at
  def floor_issued_at!
    self.issued_at = issued_at.floor
  end

  # Recalculates the value_occurs_at attribute of each forecast value
  # This is needed to keep the forecast values in sync with the time intervals
  # of the forecast bulletin
  def recalculate_value_occurs_at!
    forecast_values.each(&:calculate_occurence_date!)
  end

  # Replaces forecast values
  def save_forecast_values!
    self.class.transaction do
      forecast_values.destroy_all
      self.forecast_values = validated_forecast_values
    end
  end

  # Validates each forecast values contained in the bulletin
  # @return [ForecastValue[]] The validated forecast values
  def validated_forecast_values
    present_values = (forecast_values_attributes || []).filter { |attr| attr["value"].present? }

    present_values.map do |attr|
      forecast_value = ForecastValue.new attr.merge(forecast_bulletin: self)
      forecast_value.validate!
      forecast_value
    end
  end

  def create_event action, opts = {force: false}
    return if !opts[:force] && (previous_changes.keys - NOT_SIGNIFICANT_ATTRIBUTES).empty?

    Event::ForecastBulletin.create! eventable: self,
                                    created_by:,
                                    details: {
                                      name:, forecastable_model: forecastable_model.name
                                    },
                                    action:,
                                    forecast_bulletin_id: destroyed? ? nil : id,
                                    organisation: forecastable_model.organisation
  end
end
