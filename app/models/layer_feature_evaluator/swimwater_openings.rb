# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_feature_evaluators
#
#  id                    :integer          not null, primary key
#  type                  :string           not null
#  feature_variable_id   :integer
#  uuid                  :uuid             not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  config                :jsonb
#  forecastable_model_id :integer
#
# Indexes
#
#  index_layer_feature_evaluators_on_feature_variable_id    (feature_variable_id)
#  index_layer_feature_evaluators_on_forecastable_model_id  (forecastable_model_id)
#

class LayerFeatureEvaluator
  ###
  # @description: Projections' default layer features evaluator
  # @note: This class is used to evaluate the features of a layer, given a forecast bulletin
  ###
  class SwimwaterOpenings < LayerFeatureEvaluator
    attr_accessor :forecast_bulletin, :result_registering

    class_attribute :enabled, default: Settings.v1
    @has_feature_variable = false

    after_save_commit :add_missing_columns!

    # @description: Evaluates the features of a layer, given a forecast bulletin
    # @param forecast_bulletin [ForecastBulletin] Forecast bulletin to evaluate
    # @raise [ArgumentError] If forecast bulletin is not a ForecastBulletin
    def evaluate_features! result_registering
      unless result_registering.is_a? ResultRegistering
        fail ArgumentError, "Expected ResultRegistering, got #{result_registering.class}"
      end

      unless result_registering.forecast_bulletin.is_a? ForecastBulletin
        fail ArgumentError, "Expected ForecastBulletin, got #{result_registering.forecast_bulletin.class}"
      end

      conf = config
      h_morning = conf["h_morning"]
      h_afternoon = conf["h_afternoon"]
      h_evening = conf["h_evening"]
      horizons = conf["horizons"]
      forecast_bulletin = result_registering.forecast_bulletin
      model = forecast_bulletin.forecastable_model
      # contamination_layer = forecast_bulletin.layers

      anchor = forecast_bulletin.issued_at
      anchor += 1.day if anchor.hour >= h_evening
      anchor = DateTime.new anchor.year, anchor.month, anchor.day, h_morning
      forecast_bulletin.feature_results.delete_all

      prev_results = if model.forecast_bulletins.second_to_last
                       model.forecast_bulletins.second_to_last.last_completed_evaluation.feature_results
                     else
                       FeatureResult.where "0=1"
                     end

      horizons.each do |horizon|
        value_at =
          anchor + horizon[1].to_i.day + (horizon.length == 3 ? h_afternoon - h_morning : 0).hour

        feature_variable.layer.features.find_each do |feature|
          prev = prev_results.where(
            feature_id: feature.ogc_fid,
            feature_type: feature.class.name,
            value_at: anchor + horizon[1].to_i.day
          ).first

          if prev.nil?
            FeatureResult.create estimated_by: forecast_bulletin,
                                 evaluated_by: self,
                                 value_at:,
                                 feature:,
                                 is_functional: true,
                                 result_registering:
          else
            res = prev.dup
            res.estimated_by = forecast_bulletin
            res.result_registering = result_registering
            res.value_at = value_at
            res.save
          end
        end
      end

      update_columns! result_registering
      send_notification! forecast_bulletin
    end

    def add_missing_columns!
      horizons = config["horizons"]
      horizons.each do |c|
        Rails.logger.info "Checking #{c}"
        execute_sql! %(
          ALTER TABLE #{feature_variable.layer.sql_table_with_schema}
          ADD COLUMN IF NOT EXISTS #{c} BOOLEAN;
      )
      end
    end

    def update_columns! result_registering
      conf = config
      table = feature_variable.layer.sql_table_with_schema
      anchor = result_registering.forecast_bulletin.issued_at
      anchor += 1.day if anchor.hour >= conf["h_evening"]
      conf["horizons"].each do |c|
        d = c[1].to_i
        h = conf["h_morning"]
        h = conf["h_afternoon"] if c.length == 3

        time = anchor.beginning_of_day + d.day + h.hour
        Rails.logger.info "Evaluating #{time}"
        execute_sql! %(
          UPDATE #{table} SET #{c}=is_functional
          FROM feature_results
          WHERE result_registering_id=#{result_registering.id}
          AND feature_id=#{table}.ogc_fid AND value_at='#{time.iso8601 0}'
        )
      end
    end

    def send_notification! forecast_bulletin
      forecast_bulletin.organisation.users.each do |user|
        NotificationsMailer.with(user:, layer: feature_variable.layer).openings_notification.deliver_later
      end
    end

    def execute_sql! sql
      ActiveRecord::Base.connection_pool.with_connection { |con| con.exec_query sql }
    end

    def config
      config = {} if config.nil?
      config["max_level"] ||= config.fetch "max_level", 1000
      config["horizons"] ||= config.fetch "evaluated_horizons", %w[d0 d05 d1 d2]
      config["h_morning"] ||= config.fetch "h_morning", 6
      config["h_afternoon"] ||= config.fetch "h_afternoon", 13
      config["h_evening"] ||= config.fetch "h_evening", 18
      config
    end

    def add_missing_indexes! forecast_bulletin
    end
  end
end
