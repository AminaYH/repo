# frozen_string_literal: true

# See https://github.com/jnunemaker/flipper
require "flipper/adapters/active_record"
require "flipper/adapters/redis_cache"

def v2?
  Settings.v2
end

def flipper_ready?
  Flipper.enabled? :flipper
  true
rescue StandardError
  false
end

Flipper.class_eval do
  def self.setup_projections!
    return unless flipper_ready?

    Rails.logger.silence do
      Flipper.unregister_groups
      Flipper.features.each(&:disable) # Reset
      Flipper.enable(v2? ? :v2 : :v1)

      Flipper.register(:v1) { !v2? }

      Flipper.register(:v2) { v2? }

      Settings.features.each do |version, features|
        features.each { |feature| Flipper.enable_group feature, version }
      end
    end
  end
end

Rails.application.config.after_initialize { Flipper.setup_projections! }

Flipper.configure do |config|
  config.adapter do
    if Rails.env.test?
      # Use an in-memory adapter for testing
      Flipper::Adapters::Memory.new
    else
      redis = Redis.new url: ENV.fetch("REDIS_URL", "redis://redis:6379/0")
      redis.ping
      memory_adapter = Flipper::Adapters::Memory.new
      Flipper::Adapters::RedisCache.new memory_adapter, redis, 4800
    end
  rescue Redis::CannotConnectError
    Rails.logger.warn "Redis is not available, using memory adapter"
    Flipper::Adapters::Memory.new
  end
end
