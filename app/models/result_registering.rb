# frozen_string_literal: true

# == Schema Information
#
# Table name: result_registerings
#
#  id                         :bigint           not null, primary key
#  completed_at               :datetime
#  elapsed_time               :integer
#  started_at                 :datetime
#  status                     :string           default("pending")
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  forecast_bulletin_id       :bigint           not null
#  layer_feature_evaluator_id :bigint           not null
#
# Indexes
#
#  index_result_registerings_on_forecast_bulletin_id        (forecast_bulletin_id)
#  index_result_registerings_on_layer_feature_evaluator_id  (layer_feature_evaluator_id)
#
# Foreign Keys
#
#  fk_rails_...  (forecast_bulletin_id => forecast_bulletins.id)
#  fk_rails_...  (layer_feature_evaluator_id => layer_feature_evaluators.id)
#
class ResultRegistering < ApplicationRecord
  AVAILABLE_STATUSES = %w[pending processing completed error failed completed_with_errors].freeze

  belongs_to :forecast_bulletin, inverse_of: :result_registerings
  belongs_to :layer_feature_evaluator, inverse_of: :result_registerings
  has_many :logs, inverse_of: :result_registering, dependent: :delete_all, class_name: "ResultRegisteringLog"
  has_many :feature_results, dependent: :delete_all
  after_create_commit :analyze_data!
  after_save :broadcast_status
  has_one_attached :result_data, dependent: :purge_later
  attr_accessor :force_sync_jobs

  validates :forecast_bulletin, presence: true
  validates :layer_feature_evaluator, presence: true
  validates :result_data, presence: true, if: :external_data_source?
  validates :status, presence: true, inclusion: {in: AVAILABLE_STATUSES}

  scope :processing, -> { where(status: "processing") }
  scope :completed, -> { where(status: "completed") }
  scope :not_completed, -> { where(status: %w[processing pending]) }

  # after_initialize :fix_running_status!
  before_destroy :mark_for_cancel, if: :active?, prepend: true
  after_save :create_event
  after_save :invalidate_missing_evaluations_cache
  after_update_commit :notify_completed!, if: :saved_change_to_completed_at?
  after_destroy :invalidate_missing_evaluations_cache
  # before_update do |record|
  #  if record.completed? && record.completed_at_changed? && forecast_bulletin.last_completed_evaluation.present?
  #    record.clear_layer_cache! forecast_bulletin.last_completed_evaluation.completed_at
  #  end
  # end

  delegate :external_data_source?, to: :layer_feature_evaluator
  delegate :clear_layer_cache!, to: :forecast_bulletin
  delegate :invalidate_missing_evaluations_cache, to: :forecast_bulletin
  delegate :events, to: :forecast_bulletin, prefix: true, allow_nil: true

  # Notify the client that the result registering has been completed
  # @note This method is called after the result registering has been completed
  # @see #completed?
  def notify_completed!
    unless completed?
      return Rails.logger.error "ResultRegistering##{id} is not completed, status: #{status} ! Cancelling notification."
    end

    forecast_bulletin.notify_completed!
    # organisation = forecast_bulletin.forecastable_model.organisation
    # LayerManager.refresh_tegola_static organisation.workspace
  end

  # @description Sets the registering to be cancelled
  # @return [Boolean] true if the registering has been set to be cancelled
  def mark_for_cancel
    if active?
      Resque.redis.set "cancel_result_registering_#{id}", true
      true
    else
      Rails.logger.warn "ResultRegistering##{id} is not active, status: #{status} ! Cancelling marking for cancel."
      false
    end
  end

  # @description Checks if the registering is to be cancelled and updates the status accordingly
  # @return [Boolean] true if the registering is to be cancelled
  def handle_cancel!
    return unless marked_as_cancelled?

    Resque.redis.del "cancel_result_registering_#{id}"
    fail CancelledError, "ResultRegistering##{id} has been cancelled"
  end

  # @description Checks if the registering is to be cancelled
  # @return [Boolean] true if the registering is to be cancelled
  # @see #cancel_analysis!
  def marked_as_cancelled?
    fail "Result registering is not running" unless active?

    Resque.redis.get("cancel_result_registering_#{id}") == "true"
  end

  def active?
    %w[processing pending].include? status
  end

  # Broadcasts the result registering to the client
  # @param [Integer] current_line the current line
  # @param [Integer] total_lines the total lines
  # @param [ResultProcessingChannel] channel the channel to broadcast to
  def broadcast_status current_line = nil, total_lines = nil
    @current_line = current_line if current_line.present?
    @total_lines = total_lines if total_lines.present?

    ResultProcessingChannel.broadcast_to(
      self,
      {
        result_registering_id: id,
        total_lines:,
        current_line:,
        status:,
        elapsed_time:,
        started_at:,
        completed_at:
      }
    )
  end

  # Returns true if the registering is not the most recent
  # for then given bulletin and evaluator
  # @return [Boolean] true if the registering is not the most recent
  def obsolete?
    return false if new_record?

    last_registering = ResultRegistering.where(
      forecast_bulletin_id:,
      layer_feature_evaluator_id:
    )
                                        .where.not(started_at: nil)
                                        .order(:started_at)
                                        .last
    last_registering && last_registering.id != id
  end

  # Performas the analysis of the data
  # @note This method is called after the result registering has been created
  # @return [Boolean] true if the analysis has been performed
  # @return [Boolean] false if the analysis has not been performed
  def analyze_data! sync = false
    return false unless result_data.attached? || !external_data_source?

    if sync || force_sync_jobs
      ResultRegisteringJob.perform_now layer_feature_evaluator, self
    else
      ResultRegisteringJob.perform_later layer_feature_evaluator, self
    end
  end

  # @description Returns true if registering is complete (with or without error)
  # @return [Boolean] true if registering is complete (with or without error)
  # @see #completed_at
  def completed?
    completed_at.present?
  end

  # @description Marks the registering as completed
  # @return [Boolean] true if the registering has been marked as completed
  def complete!
    update! status: :completed, completed_at: Time.zone.now
  end

  # Checks if the registering is really running
  # @return [Boolean] true if the registering is really running
  def job_running?
    return false if completed?

    Resque.workers.any? do |worker|
      next unless worker.processing["queue"] == "result_registering"

      arg = worker.processing["payload"]["args"].first
      next unless arg && arg["job_class"] == "ResultRegisteringJob"

      registering_globalid = arg["arguments"].last["_aj_globalid"]
      registering_globalid == to_global_id.to_s
    end
  end

  private

  def fix_running_status!
    return unless !force_sync_jobs && status == "processing" && !job_running?

    update! status: "error", completed_at: Time.zone.now
  end

  def create_event
    return unless previous_changes.key? "status" # Only create event when status changes
    return if %w[completed error completed_with_errors].exclude? status

    Event::ForecastBulletin.create!(
      eventable: forecast_bulletin,
      created_by: nil,
      occured_at: completed_at,
      details: {
        name: forecast_bulletin.name,
        forecastable_model: forecast_bulletin.forecastable_model.name,
        result_registering: {
          id:,
          status:,
          started_at:,
          completed_at:,
          elapsed_time:
        }
      },
      action: "result_registering.#{status}",
      forecast_bulletin_id: forecast_bulletin.id,
      organisation: forecast_bulletin.forecastable_model.organisation
    )
  end

  class CancelledError < StandardError; end
end
