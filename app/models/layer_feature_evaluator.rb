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

class LayerFeatureEvaluator < ApplicationRecord
  INSERT_BATCH_SIZE = 1000
  require_dependency "layer_feature_evaluator/external_api"
  require_dependency "layer_feature_evaluator/legacy"
  require_dependency "layer_feature_evaluator/value_formatter"
  require_dependency "layer_feature_evaluator/flood_to_scenario"

  belongs_to :feature_variable, optional: true, inverse_of: :layer_feature_evaluator, dependent: :destroy
  belongs_to :forecastable_model, optional: true, inverse_of: :layer_feature_evaluators
  has_many :feature_results, as: :evaluated_by, before_add: :before_feature_result_add, dependent: :delete_all
  has_many :result_registerings, dependent: :destroy

  after_initialize :load_feature_classes

  accepts_nested_attributes_for :feature_variable

  validates :type, presence: true
  validates :forecastable_model_id,
            uniqueness: {scope: :type},
            allow_nil: false,
            if: -> { type == "LayerFeatureEvaluator::FloodToScenario" }
  before_save :default_values

  @has_feature_variable = false

  def self.enabled?
    true
  end

  class << self
    attr_reader :has_feature_variable
  end

  def self.available forecastable_model = nil
    all = [default, LayerFeatureEvaluator::ExternalApi]
    all += subclasses.flatten.uniq
    all += subclasses.map(&:subclasses).flatten.uniq
    all = all.filter(&:enabled?)
             .filter do |evaluator|
      forecastable_model.nil? || forecastable_model.layer_feature_evaluators.where(type: evaluator.name).empty?
    end
    all.compact.uniq
  end

  def self.original_type
    evaluator_sub_type = nil
    module_parents.each do |m_parent|
      return evaluator_sub_type || self if m_parent == base_class

      evaluator_sub_type = m_parent
    end
  end

  def self.default
    Settings.v1 ? LayerFeatureEvaluator::Legacy : LayerFeatureEvaluator::Dependencies
  end

  def self.available_as_json forecastable_model = nil
    available(forecastable_model).map { |e| {name: e.name, config_schema: e.config_schema} }
  end

  # Returns the path of the JSON schema for the configuration of this evaluator.
  #
  # @return [String] the JSON schema path
  # @see https://json-schema.org/
  # @example
  #   LayerFeatureEvaluator::ExternalApi.config_schema_path
  #   #=> "app/app/models/layer_feature_evaluator/external_api_config.json_schema"
  #   LayerFeatureEvaluator::ExternalApi::SecondarySubstation.config_schema_path
  #   #=> "app/app/models/layer_feature_evaluator/external_api_config.json_schema"
  #   LayerFeatureEvaluator::Dependencies.config_schema_path
  ##=> "app/app/models/layer_feature_evaluator/dependencies_config.json_schema"
  def self.config_schema_path
    basename = name.split "::"
    path = File.join __dir__, basename.first.underscore, "#{basename.second.underscore}_config.json_schema"
    File.exist?(path) ? path : nil
  end

  def self.config_schema
    JSON.parse File.read(config_schema_path) if config_schema_path.present?
  end

  def enabled?
    self.class.enabled?
  end

  def external_data_source?
    false
  end

  # Calculates total result registerings disk usage for this evaluator
  # @return [Integer] total disk usage in bytes
  def disk_usage
    ActiveStorage::Attachment.joins(:blob).where(record: result_registerings).sum(:byte_size)
  end

  def result_path(*_args)
    nil
  end

  def original_type
    self.class.original_type
  end

  def to_s
    "#{I18n.t self.class.name} [#{id}]"
  end

  def config_schema
    self.class.config_schema
  end

  def evaluate_features!
    fail NotImplementedError
  end

  def normalize_results results
    now = Time.zone.now
    results.map do |result|
      result.merge created_at: now, updated_at: now, evaluated_by_type: self.class.to_s, evaluated_by_id: id
    end
  end

  def save_results! results, forecast_bulletin
    forecast_bulletin.feature_results.delete_all
    FeatureResult.insert_all! normalize_results(results)
  end

  def format_result results
    now = Time.zone.now
    results.map do |result|
      result.each_key { |attr| r.delete attr if FeatureResult.attribute_names.exclude? attr }
      result.merge created_at: now, updated_at: now, evaluated_by_type: self.class.to_s, evaluated_by_id: id
    end
  end

  private

  def load_feature_classes
    FeatureClass.load_all
  end

  def before_feature_result_add feature_result
    # dummy
    feature_result
  end

  def default_values
    self.config ||= {}
  end
end
