# frozen_string_literal: true

class ApplyLayerDependencyMappingJob < ApplicationJob
  queue_as :default

  def perform mapping
    mapping.apply!
  end
end
