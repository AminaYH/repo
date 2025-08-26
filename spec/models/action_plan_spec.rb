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

# frozen_string_literal: true

require "rails_helper"

# frozen_string_literal: true


RSpec.describe ActionPlan, type: :model do
  let(:organisation) { create(:organisation) }
  let!(:plan) { create(:action_plan, organisation: organisation, with_triggers: false) }
  let!(:layer) { create(:stations_layer,organisation: organisation)}
  let!(:feature) {layer.features.create!(name: "Test Feature", layer_id: layer.id) if layer.features.empty?}
  let!(:reference) { layer.features.first }
  let!(:trigger_layer ){create(:scenario_layer, reference: reference, organisation: organisation, reference_level: 5.0)}
  let!(:validity_layer ){create(:scenario_layer, reference: reference, organisation: organisation, reference_level: 4.0)}

  describe "validations" do
    it "does not allow multiple triggers for the same reference" do
      scenario = create(:scenario_layer,
        reference: reference,
        organisation: organisation
      )
      create(:action_plan_trigger, action_plan: plan, layer: scenario)
      duplicate_trigger = build(:action_plan_validity_trigger, action_plan: plan, layer: scenario)
      plan.action_plan_validity_triggers << duplicate_trigger
      plan.valid? 
      expect(plan.errors[:base]).to include(a_string_matching(/Multiple triggers\/validity triggers/))
    end
   
  it "allows different triggers for different references" do
     references = create_list(:stations_layer, 3).map(&:features).map(&:first)
     scenarios = references.map { |ref| create(:scenario_layer, reference: ref,organisation: organisation) }
      create(:action_plan_trigger, action_plan: plan, layer: scenarios.first)
      scenarios.drop(1).each do |scenario|
        plan.action_plan_validity_triggers << build(
          :action_plan_validity_trigger,
          action_plan: plan,
          layer: scenario
        )
      end

      expect(plan).to be_valid
    end
 
     context "validity_triggers_must_exceed_triggers" do
      it "is invalid if a validity trigger's reference_level is not greater than all triggers" do
      create(:action_plan_trigger, action_plan: plan, layer: trigger_layer)
      plan.validity_triggers << validity_layer
      plan.reload
      plan.triggers.reload
      plan.valid? 
      expect(plan.valid?).to be_falsey
      expect(plan.errors[:base]).to include(a_string_matching(/Validity triggers must always be greater/))
    end

      it "is valid if all validity triggers have reference_level greater than all triggers" do
        trigger_layer = create(:scenario_layer, reference: reference, organisation: organisation, reference_level: 5.0)
        validity_layer = create(:scenario_layer, reference: reference, organisation: organisation, reference_level: 6.0)
        create(:action_plan_trigger, action_plan: plan, layer: trigger_layer)
        plan.validity_triggers << validity_layer
        plan.reload
        plan.triggers.reload
        expect(plan.valid?).to be_truthy
      end
    end
end
end

