# frozen_string_literal: true

class ResultProcessingChannel < ApplicationCable::Channel
  def subscribed
    # stream_from "some_channel"
    Rails.logger.debug "ResultProcessingChannel: subscribed"
    stream_for :all
    ResultRegistering.not_completed.all.find_each { |result_registering| stream_for result_registering }
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
    Rails.logger.debug "ResultProcessingChannel: unsubscribed"
  end
end
