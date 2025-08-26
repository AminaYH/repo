# frozen_string_literal: true

# == Schema Information
#
# Table name: action_plans
#
#  id                  :bigint           not null, primary key
#  comment             :text
#  cost                :float
#  cost_unit           :string
#  hazard_limitation   :jsonb
#  implementation_time :interval
#  name                :string
#  reputation_impact   :integer
#  stakes_relation     :string           default("apply_to")
#  validity_time       :interval
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  derived_from_id     :bigint
#  organisation_id     :bigint           not null
#
# Indexes
#
#  index_action_plans_on_derived_from_id  (derived_from_id)
#  index_action_plans_on_organisation_id  (organisation_id)
#
# Foreign Keys
#
#  fk_rails_...  (derived_from_id => action_plans.id)
#  fk_rails_...  (organisation_id => organisations.id)
#
class ActionPlan < ApplicationRecord
  include Eventable
  include ResourceSharable

  belongs_to :organisation
  belongs_to :derived_from, class_name: "ActionPlan", optional: true

  has_many :actions, dependent: :destroy
  accepts_nested_attributes_for :actions, reject_if: :all_blank, allow_destroy: true

  has_many :feature_configuration_action_plans, dependent: :destroy
  has_many :features, through: :feature_configuration_action_plans, source: :feature_configuration

  has_many :layer_action_plans, dependent: :destroy
  has_many :layer_features, through: :layer_action_plans, source: :layer

  attr_writer :impacted_features_attributes

  has_many :action_plan_triggers, dependent: :destroy
  has_many :triggers, through: :action_plan_triggers, source: :layer

  has_many :action_plan_validity_triggers, dependent: :destroy
  has_many :validity_triggers, through: :action_plan_validity_triggers, source: :layer

  validate :unique_reference_per_trigger_and_validity
  validate :validity_triggers_must_exceed_triggers

  after_save :update_hazard_limitation
  
def update_hazard_limitation
  values = validity_triggers.map do |trigger|
    ::Regexp.last_match(1).to_f if trigger.name =~ /\A([\d\.]+)/
  end.compact

  self.hazard_limitation = values.max&.to_s
end

  def unique_reference_per_trigger_and_validity
    all_layer_ids = action_plan_triggers.pluck(:layer_id) + action_plan_validity_triggers.pluck(:layer_id)

    duplicates = all_layer_ids.group_by(&:itself).select { |_k, v| v.size > 1 }.keys
    if duplicates.any?
      errors.add(:base, "Multiple triggers/validity triggers for the same layer(s): #{duplicates.join(', ')} are not allowed")
    end
  end

  def validity_triggers_must_exceed_triggers
  trigger_values = triggers.map(&:reference_level).compact
  validity_values = validity_triggers.map(&:reference_level).compact
  return if trigger_values.empty? || validity_values.empty?
  max_trigger = trigger_values.max
  min_validity = validity_values.min

  if min_validity <= max_trigger
    errors.add(:base, "Validity triggers must always be greater than all triggers (max trigger: #{max_trigger}, min validity: #{min_validity})")
  end
  end


  def impacted_features
    layer_action_plans.includes([:layer]).map do |lf|
      if lf.layer.nil?
        {prio: 0, featureType: "all", label: "Tous les enjeux du territoire"}
      elsif lf.filter.nil?
        {
          prio: 1,
          featureId: "layer-" + lf.layer.id.to_s,
          featureType: "layer",
          label: "Tous les enjeux de type: #{lf.layer.name}"
        }
      else
        {
          prio: 1,
          featureId: "layer-" + lf.layer.id.to_s + "-sub-" + lf.filter["index"].to_s,
          featureType: "subLayer",
          label: "Tous les enjeux de type: #{lf.filter["name"]}"
        }
      end
    end + features.map { |ft| {prio: 2, feature_id: ft.feature_id, feature_type: ft.feature_type, label: ft.label} }
  end

  def impacted_features_attributes= impacted_features_attributes
    layer_action_plans.destroy_all
    feature_configuration_action_plans.destroy_all
    impacted_features_attributes.each do |ft|
      case ft["feature_type"]
        when "all"
          layer_action_plans << LayerActionPlan.find_or_create_by(action_plan: self, layer_id: nil)
        when "layer"
          layer_action_plans << LayerActionPlan.find_or_create_by(
            action_plan: self,
            layer_id: ft["feature_id"].split("-")[1].to_i
          )
        when "subLayer"
          l = Layer.find ft["feature_id"].split("-")[1]
          idx = ft["feature_id"].split("-")[3].to_i
          filter = l.group_options[idx]
          filter["index"] = idx
          layer_action_plans << LayerActionPlan.find_or_create_by(action_plan: self, layer_id: l.id, filter:)
        else
          unless ft[:feature_type]
            ft[:feature_type] = Layer.find(ft[:layer_id]).base_feature_type
            ft.delete "layer_id"
          end
          conf = FeatureConfiguration.find_or_create_by ft
          conf.save! if conf.id.nil?
          feature_configuration_action_plans << FeatureConfigurationActionPlan.find_or_create_by(
            action_plan: self,
            feature_configuration: conf
          )
      end
    end
  end

  def staff
    actions.where(action_type: "staff").sum { |a| a[:specifications]["count"] || 1 }
  end

  def skills
    actions.where(action_type: "staff").filter_map { |a| a[:specifications]["skills"] }
           .join ", "
  end

  def crisis_cells
    cells = organisation.crisis_cells
    ids = actions.filter_map(&:crisis_cells).flatten.compact.uniq
    ids.map do |c|
      cell = cells.find c
      {id: cell.id, name: cell.name, color: cell.color}
    end
  end

  def assets
    actions.where(action_type: "asset").filter_map do |a|
      if a[:specifications]["asset"]
        if Asset.find_by id: a[:specifications]["asset"]
          [
            Asset.find_by(id: a[:specifications]["asset"]).asset_type,
            a[:specifications]["count"] || 1
          ]
        else
          [
            nil,
            a[:specifications]["count"] || 1
          ]
        end
      end
    end
  end

  def event_details
    name
  end

  def comment_plain
    doc = Nokogiri::HTML.fragment(comment || "")
    doc.search("br").each { |node| node.replace "\n" }
    doc.search("p, div, h1, h2, h3, h4, h5, h6, li").each { |node| node.after "\n" }
    doc.text.squeeze(" ").squeeze("\n").strip
  end
end
