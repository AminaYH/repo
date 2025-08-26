# frozen_string_literal: true

class ForecastBulletinChannel < ApplicationCable::Channel
  def subscribed
    # stream_from "some_channel"
    Rails.logger.debug "ForecastBulletinChannel: subscribed"
    stream_for :all
    ForecastBulletin.all.find_each { |bulletin| stream_for bulletin }
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
    Rails.logger.debug "ForecastBulletinChannel: unsubscribed"
  end
end
