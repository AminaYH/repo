# frozen_string_literal: true

class TegolaRefresher < ApplicationJob
  queue_as :default

  def perform layer, workspace = ""
    if layer
      LayerManager.refresh_tegola layer
    elsif workspace
      LayerManager.refresh_tegola_workspace workspace
    else
      fail ArgumentError "Refresher should be called with a layer or a workspace param"
    end
  end
end
