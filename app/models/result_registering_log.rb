# frozen_string_literal: true
# == Schema Information
#
# Table name: result_registering_logs
#
#  id                    :integer          not null, primary key
#  result_registering_id :integer          not null
#  feature_type          :string
#  feature_id            :integer
#  level                 :string
#  message               :string
#  details               :jsonb
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_result_registering_logs_on_feature_type_and_feature_id  (feature_type,feature_id)
#  index_result_registering_logs_on_result_registering_id        (result_registering_id)
#

class ResultRegisteringLog < ApplicationRecord
  LOG_LEVELS = {info: 0, warn: 1, error: 2}.freeze
  validates :level, inclusion: {in: LOG_LEVELS.keys.map(&:to_s)}
  belongs_to :result_registering, inverse_of: :logs
  belongs_to :feature, polymorphic: true, optional: true

  scope :errors, -> { where(level: "error") }

  def self.ransackable_attributes _auth_object = nil
    %w[level message]
  end

  def self.log_levels
    ResultRegisteringLog::LOG_LEVELS.keys
  end

  def bootstrap_color
    case level.to_s
      when "info"
        "info"
      when "warn"
        "warning"
      when "error"
        "danger"
      else
        "secondary"
    end
  end
end
