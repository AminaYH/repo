# frozen_string_literal: true

SENTRY_RATE_LIMIT = 0.01

Sentry.init do |config|
  config.breadcrumbs_logger = %i[active_support_logger http_logger]
  config.enabled_environments = ["production", ENV.fetch("SENTRY_ENV", nil), ENV.fetch("HOST", nil)].compact
  config.excluded_exceptions += [
    "ActionController::RoutingError",
    "ActiveRecord::RecordNotFound",
    "ActionController::InvalidAuthenticityToken",
    "ActionView::Template::Error"
  ]
  config.release = "Projections@#{Settings.projections_version}+#{Settings.projections_build_revision}"
  config.environment = ENV["HOST"] || Settings.projections_environment

  config.traces_sampler = lambda do |sampling_context|
    # transaction_context is the transaction object in hash form
    # keep in mind that sampling happens right after the transaction is initialized
    # for example, at the beginning of the request
    transaction_context = sampling_context[:transaction_context]

    # transaction_context helps you sample transactions with more sophistication
    # for example, you can provide different sample rates based on the operation or name
    op = transaction_context[:op]
    transaction_name = transaction_context[:name]

    case op
      when /rails.request/
        case transaction_name
          when /health/, %r(/), %r(/users/sign_in)
            0.0 # ignore health_check requests
          else
            SENTRY_RATE_LIMIT
        end
      else
        Rails.logger.warn "Unknown op: #{op}"
        SENTRY_RATE_LIMIT
    end
  end
end
