# frozen_string_literal: true
# == Schema Information
#
# Table name: feature_configurations
#
#  id                             :integer          not null, primary key
#  feature_type                   :string           not null
#  feature_id                     :integer          not null
#  criticality                    :integer
#  hazard_limitation              :jsonb
#  affected_population            :integer
#  affected_population_attributes :jsonb
#  repair_cost                    :integer
#  repair_delay                   :interval
#  organigram                     :jsonb
#  comments                       :text
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  label                          :string
#
# Indexes
#
#  by_feature                               (feature_type,feature_id) UNIQUE
#  index_feature_configurations_on_feature  (feature_type,feature_id)
#

class FeatureConfiguration < ApplicationRecord
  include Commentable
  belongs_to :feature, polymorphic: true, inverse_of: :configurations
  has_many :feature_configuration_contacts, dependent: :destroy
  has_many :contacts, through: :feature_configuration_contacts
  accepts_nested_attributes_for :contacts
  has_many :feature_configuration_action_plans, dependent: :destroy
  has_many :action_plans, through: :feature_configuration_action_plans
  accepts_nested_attributes_for :action_plans
  delegate :organisation, to: :feature
  delegate :label, to: :feature
  after_update :set_feature_label

  attr_accessor :action_plans_attributes

  def action_plans_attributes organisation = nil
    organisation ||= self.organisation
    layer = feature.layer
    # organisation.layers.where(id: feature.layer_id).first || organisation.layers.where(original_layer: feature.layer).first
    # layer = layer.parent if layer.parent
    overwritten_ids = action_plans.filter_map(&:derived_from_id)
    plan_ids = action_plans.map(&:id) + organisation.action_plans.where.not(id: overwritten_ids).joins(:layer_action_plans).where.not("layer_action_plans.action_plan_id": nil).select("action_plans.*, layer_action_plans.action_plan_id, layer_action_plans.filter, layer_action_plans.layer_id").filter_map do |p|
      lay = organisation.layers.find p[:layer_id] if p[:layer_id]
      next unless p[:layer_id].nil? || (p[:layer_id] && !p[:filter] && (lay.id == layer.id || (lay.child? && lay.oldest_parent.id == layer.id && lay.features.where(
        lay.parent_filter
      ).where(ogc_fid: feature.id).any?))) || (p[:layer_id] && p[:filter] && (p[:layer_id] == layer.id || (lay.child? && lay.oldest_parent.id == layer.id && lay.features.where(
        lay.parent_filter
      ).where(ogc_fid: feature.id).any?)) && lay.features.where(
        p[:filter]["filter"].sub(/(?<!=)\'(?!$)/, "''") # rubocop:disable Style/RedundantRegexpEscape
      ).where(ogc_fid: feature.id).any?)

      p.id
    end
    organisation.action_plans.where id: plan_ids
  end

  private

  def set_feature_label
    if label != self[:label]
      feature.update_column(:feature_label, self[:label])
    end
  rescue StandardError
    Rails.logger.info("No custom label possible for this class")
  end
end
