# frozen_string_literal: true

class LayerChannel < ApplicationCable::Channel
  def subscribed
    # stream_from "some_channel"
    Rails.logger.debug "LayerChannel: subscribed"
    stream_for :all
    Layer.all.find_each { |layer| stream_for layer }
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
    Rails.logger.debug "LayerChannel: unsubscribed"
  end
end
