# frozen_string_literal: true

# Job to register results from outside of the application
class ResultRegisteringJob < ApplicationJob
  queue_as :result_registering

  retry_on ActiveRecord::StatementInvalid, wait: :polynomially_longer, attempts: 10
  retry_on PG::QueryCanceled, wait: :polynomially_longer, attempts: 3

  before_perform do |job|
    registering = job.arguments.last
    registering.update status: "processing", started_at: Time.zone.now, completed_at: nil, elapsed_time: nil
    registering.logs.create! level: :info, message: "Job started"
  end

  after_perform do |job|
    registering = job.arguments.last
    now = Time.zone.now
    status = if registering.logs.where(level: "error").any?
               :completed_with_errors
             else
               :completed
             end
    registering.update(
      status: status,
      completed_at: Time.zone.now,
      elapsed_time: Integer(now - registering.started_at)
    )
    registering.logs.create!(level: status == :completed ? "info" : "warn", message: status)
  end

  # @description: Evaluates and/or register results
  #
  # @param [LayerFeatureEvaluator] layer_feature_evaluator
  # @param [ResultRegistering] result_registering
  # @return [ResultRegistering] the result registering
  def perform evaluator, result_registering
    fail "ResultRegisteringJob: evaluator is not a LayerFeatureEvaluator" unless evaluator.is_a? LayerFeatureEvaluator
    unless result_registering.is_a? ResultRegistering
      fail "ResultRegisteringJob: result_registering is not a ResultRegistering"
    end

    result_registering = ResultRegistering.includes(forecast_bulletin: {forecast_values: {feature: :layer}}).find(result_registering.id)

    if evaluator.external_data_source?
      evaluator.register_result! result_registering
    else
      evaluator.evaluate_features! result_registering
    end

    result_registering
  rescue StandardError => error
    Rails.logger.error "ResultRegisteringJob: #{error.message}"
    now = Time.zone.now
    result_registering.update!(
      status: :failed,
      completed_at: now,
      elapsed_time: Integer(now - result_registering.started_at)
    )
    result_registering.logs.create! level: "error", message: error.message, details: error.backtrace
  end
end
