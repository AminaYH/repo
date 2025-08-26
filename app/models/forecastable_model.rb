# frozen_string_literal: true

# == Schema Information
#
# Table name: forecastable_models
#
#  id                :bigint           not null, primary key
#  attribute_name    :string           not null
#  display_intervals :jsonb
#  forecasted_type   :string
#  functional_type   :string           default("map_day")
#  interval_type     :string           default("hours"), not null
#  layer_paint       :jsonb
#  name              :string           not null
#  time_intervals    :jsonb            not null, is an Array
#  type              :string           default("ForecastableModel::UserDefined"), not null
#  unit              :string
#  variable_name     :string           default("Hauteur d'eau")
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  organisation_id   :bigint
#
# Indexes
#
#  index_forecastable_models_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#
class ForecastableModel < ApplicationRecord
  abstract_class
  belongs_to :organisation
  has_many :forecast_alternatives, dependent: :destroy
  has_many :forecast_bulletins, through: :forecast_alternatives
  has_many :forecastable_model_entries, inverse_of: :forecastable_model, dependent: :delete_all
  has_many :layer_feature_evaluators, dependent: :destroy, inverse_of: :forecastable_model
  has_many :requirements, as: :dependency, dependent: :destroy
  has_many :scenarios, class_name: "::Layer", dependent: :nullify

  accepts_nested_attributes_for :forecast_alternatives, allow_destroy: true
  accepts_nested_attributes_for :forecastable_model_entries, allow_destroy: true, reject_if: :all_blank
  accepts_nested_attributes_for :layer_feature_evaluators, allow_destroy: true

  serialize :time_intervals, coder: TimeIntervalSerializer
  serialize :display_intervals, coder: TimeIntervalSerializer

  validates :name, presence: true, uniqueness: {scope: [:organisation]}
  validates :time_intervals, presence: true
  validates :interval_type, inclusion: {in: %w[hours days weeks]}
  validates :forecasted_type, presence: true, if: -> { type == "ForecastableModel::Layer" }

  delegate :layer, to: :layer_feature_evaluators

  before_validation :set_type

  def self.policy_class
    ::ForecastableModelPolicy
  end

  def self.uniq_periods interval_type = "hours"
    dys_periods = select(:time_intervals).where(interval_type:).distinct.map(&:time_intervals).flatten.uniq
    return dys_periods + [TimeInterval.new(from: -1, to: -1)] if dys_periods.any? # Functional interval

    Rails.logger.warn "No time intervals found ! Is there any forecastable model configured ?"
    []
  end

  def self.available_for_forecast
    ForecastableModel.all.map(&:model)
  end

  def self.intervals_with_colors
    size = all.map(&:time_intervals).flatten.uniq.count
    uniq_periods.filter { |interval| Integer(interval.from) >= 0 }
                .map.with_index do |interval, index|
      interval.color = LayerStyle.color_gradient(0, size - 1).get_color(index).html
      interval
    end
  end

  def sources
    fail NotImplementedError
  end

  def forecasted_class
    forecasted_type.constantize
  rescue NameError
    nil
  end

  def identifier
    forecasted_type&.constantize&.human_attribute_name(attribute_name) || "name"
  end

  def last_bulletin
    forecast_bulletins.order(issued_at: :desc).first
  end

  def evaluate_features! forecast_bulletin
    Rails.logger.info "Evaluating forecastable model #{name} for forecast bulletin #{forecast_bulletin.id}"
    layer_feature_evaluators.map do |evaluator|
      next if evaluator.external_data_source? # External data source are not evaluated here

      Rails.logger.info "Evaluating with #{evaluator.to_s.inspect} for forecast bulletin #{forecast_bulletin.id}"
      begin
        ResultRegistering.create! forecast_bulletin:, layer_feature_evaluator: evaluator
      rescue StandardError => error
        Rails.logger.error "Error while evaluating forecastable model #{self.class.name} with id #{id} and name #{name}: #{error.message}"
        Rails.logger.error error.backtrace.join("\n")
      end
    end
  end

  def last_results
    return FeatureResult.none if forecast_bulletins.last.nil? || forecast_bulletins.last.last_completed_evaluation.nil?

    forecast_bulletins.last.last_completed_evaluation.feature_results
  end

  def name_attribute
    attribute_name || :name
  end

  # @return [Array<ForecastableModelEntry>|Array<FeatureClass>]
  def filter_options_for source
    return [] if (layer.group_options || []).compact.empty?

    Rails.cache.fetch "filter_options/layer_#{layer.id}/#{layer.updated_at}/#{source}" do
      first_group, second_group = layer.group_options
      source_name = source.public_send first_group
      layer.feature_class.where("#{first_group} = ?", source_name)
           .select("DISTINCT #{second_group}")
           .order(second_group)
           .map(&second_group.to_sym)
    end
  rescue StandardError => error
    Rails.logger.error "Error while filtering options for #{source}: #{error.message}"
    Rails.logger.error error.backtrace.join("\n")
    []
  end

  # @param [ForecastAlternative] forecast_alternative
  # @return [ForecastAlternative]
  def forecast_alternative_or_default forecast_alternative = nil
    return forecast_alternative if forecast_alternative.present?

    forecast_alternatives.first if forecast_alternatives.count == 1
  end

  # Ajouter une couleur correspondante à chaque intervale
  # @return [Array]
  def intervals_with_colors
    return if display_intervals.blank?

    size = display_intervals.count
    display_intervals.map.with_index do |interval, index|
      interval.color = interval.color || LayerStyle.color_gradient(0, size - 1).get_color(index).html
      interval
    end
  end

  # Return the last issued forecast bulletins having the same issued_at date
  # @return [Array<ForecastBulletin>]
  def last_issued_forecast_bulletins
    last_issue_date = forecast_bulletins.order(issued_at: :desc).first&.issued_at
    return [] unless last_issue_date

    forecast_bulletins.where(issued_at: last_issue_date).order(forecast_alternative_id: "DESC")
  end

  # get latest emitted and completed forecast bulletin
  def last_completed
    forecast_bulletins
      # .includes(:result_registerings, forecast_alternative: :forecastable_model)
      .order(issued_at: "DESC", forecast_alternative_id: "DESC")
      .find(&:evaluations_complete?)
  end

  def has_scenario
    scenarios.imported.any?
  end

  def has_threats
    FeatureThreat.where(scenario: scenarios).any?
  end


  private

  # @return [ForecastableModel] self
  # @raise [RuntimeError] if the model is not valid
  def set_type
    forecasted_type.constantize
  rescue NameError
    self.forecasted_type = nil
  ensure
    self.type = forecasted_type.present? ? "ForecastableModel::Layer" : "ForecastableModel::UserDefined"
    becomes type.constantize
  end
end
