# frozen_string_literal: true

class ThreatsEvaluatorJob < ApplicationJob
  queue_as :queue
  # queue_as :db_intensive

  def perform scenario
    ThreatsEvaluatorService.evaluate_scenario scenario
  end
end
