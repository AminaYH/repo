# frozen_string_literal: true

Kaminari.configure do |config|
  # config.default_per_page = 25
  # config.max_per_page = nil
  # config.window = 4
  # config.outer_window = 0
  # config.left = 0
  # config.right = 0
  # config.page_method_name = :page
  # config.param_name = :page
  # config.max_pages = nil
  # config.params_on_first_page = false
end

Rails.application.config.to_prepare do
  Kaminari::Helpers::Tag.class_eval do
    def page_url_for page
      params = params_for page
      params[:only_path] = true
      @template.url_for params
    rescue ActionController::UrlGenerationError
      Projections::Plugin.registered_plugins.each do |plugin_key, plugin|
        Rails.logger.debug "Trying to generate url for #{plugin_key} plugin"
        begin
          return plugin.engine.routes.url_helpers.url_for params
        rescue ActionController::UrlGenerationError
          next
        end
      end
    rescue ActionController::UrlGenerationError
      @template.main_app.url_for params
    end
  end
end
