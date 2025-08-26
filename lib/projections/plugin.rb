# frozen_string_literal: true

module Projections
  class Plugin
    @registered_plugins = {}.freeze

    attr_accessor :id,
                  :name,
                  :url,
                  :author,
                  :version,
                  :links,
                  :policy_class,
                  :path,
                  :engine,
                  :helpers,
                  :layer_feature_evaluator_details_procedure

    class << self
      attr_accessor :registered_plugins
    end

    def self.include_helpers!
      registered_plugins.each_value do |plugin|
        next unless plugin.helpers

        plugin.helpers.each { |helper| ActionView::Base.send :include, helper } # rubocop:disable Style/SendWithLiteralMethodName,Style/Send
      end
    end

    def self.register(id, &)
      plugin = new
      plugin.id = id.to_sym
      plugin.instance_eval(&)
      # plugin.engine = Object.const_get("#{plugin.id.to_s.classify}::Engine")
      registered_plugins[plugin.id] = plugin
      Rails.logger.info "Plugin #{plugin.id} (#{plugin.name}) loaded"
      plugin
    end

    def self.load_plugins
      Rails.logger.info "LOADING ALL PLUGINS"
      Dir[File.join(File.dirname(__FILE__), "../../plugins/*")].each do |plugin|
        # Add the plugin directories to rails autoload paths
        engine_cfg = Rails::Engine::Configuration.new plugin.to_s
        engine_cfg.paths.add "config", eager_load: true
        engine_cfg.eager_load_paths.each { |dir| Rails.autoloaders.main.push_dir dir }

        if File.exist? "#{plugin}/init.rb"
          Rails.logger.debug "Found plugin #{File.absolute_path plugin}"
          require "#{plugin}/init"
        end
      end
    end
  end
end
