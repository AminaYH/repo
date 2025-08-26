# frozen_string_literal: true

class EventChannel < ApplicationCable::Channel
  def subscribed
    # stream_from "some_channel"
    if params["forecastBulletinId"].present?
      Rails.logger.debug "EventChannel: subscribed to forecast_bulletin_id: #{params["forecastBulletinId"]}"
      stream_for ForecastBulletin.find(params["forecastBulletinId"])
    else
      Rails.logger.debug "EventChannel: subscribed to all events"
      stream_for :all
    end
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
    Rails.logger.debug "EventChannel: unsubscribed"
  end
end
