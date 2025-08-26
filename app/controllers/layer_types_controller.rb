# frozen_string_literal: true

class LayerTypesController < ApplicationController
  # GET /layer_types
  # GET /layer_types.json
  def index
    @layer_types = LayerType.all
    authorize @layer_types
  end
end
