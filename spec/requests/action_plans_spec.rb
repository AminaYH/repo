require 'rails_helper'

RSpec.describe "ActionPlans", type: :request do
  let(:organisation) { create(:organisation) }
  let(:superadmin) { create(:user, :superadmin) }
  let!(:plan) { create(:action_plan, organisation: organisation, with_triggers: false) } 
  let!(:plans) { create_list(:action_plan, 3, organisation: organisation, with_triggers: false) }

  let!(:layer) { create(:stations_layer,organisation: organisation)}
  let!(:layers){      create_list(:stations_layer, 3, organisation: organisation)}
  let!(:feature) {layer.features.create!(name: "Test Feature", layer_id: layer.id) if layer.features.empty?}
  let!(:reference) {layer.features.first}
  let!(:stations){ layer.feature_class.all }
  
  let!(:scenarios_stations) do
  stations.flat_map.with_index do |station, station_index|
  (1..3).map do |i|
    create(:scenario_layer,
      reference: station,
      organisation: organisation,
      reference_level: i + station_index + 1  # deterministic, different per scenario
    )
  end
end
end

  before do
    sign_in superadmin
  end

  describe "GET /action_plans/by_scenario" do
    it "returns only plans with triggers matching scenario_ids and reference_level conditions" do
      layers.each do |layer|
        layer.features.create!(name: "Test Feature", layer_id: layer.id) if layer.features.empty?
      end

      references = layers.map(&:features).map(&:first)
      raise "No references found in layers!" if references.empty?
      scenarios = references.map.with_index do |ref, index|
        create(:scenario_layer,
          reference: ref,
          organisation: organisation,
          reference_level: index + 1.0   
        )
      end
    
      create(:action_plan_trigger, action_plan: plan, layer: scenarios.first)
      scenarios.drop(1).each do |scenario|
        plan.action_plan_validity_triggers.create!(
          action_plan: plan,
          layer: scenario
        )
      end

      get by_scenario_action_plans_url(format: :json, scenario_id: scenarios.first.id, oid: organisation.id )
      expect(response).to have_http_status(:ok)

    json = JSON.parse(response.body) 
    expect(json.map { |ap| ap["id"] }).to include(plan.id)

  
    end
   
   it "restuns plans when there is one layer with une sation and each station has multiple scenarios with diffrent refrence level" do
    scenarios = create_list(:scenario_layer, 3,  organisation: organisation, reference: reference)
    scenarios.each_with_index do |scenario, index| 
      scenario.update(reference_level: index + 1)
    end
    create(:action_plan_trigger, action_plan: plan, layer: scenarios.first)
    scenarios.drop(1).each do |scenario|
      plan.action_plan_validity_triggers.create!(action_plan: plan, layer: scenario)
    end
    get by_scenario_action_plans_url(format: :json, scenario_id: scenarios.first.id, oid: organisation.id)
    expect(response).to have_http_status(:ok)
    

    json = JSON.parse(response.body)
    expect(json.map { |ap| ap["id"] }).to include(plan.id)
  end

   it "returns plans when there is one layer, multiple stations, and each station has multiple scenarios" do
     create(:action_plan_trigger, action_plan: plan, layer: scenarios_stations.first)
     scenarios_stations.drop(1).each do |scenario|
        plan.action_plan_validity_triggers.create!(action_plan: plan, layer: scenario)
      end
      get by_scenario_action_plans_url(format: :json, scenario_id: scenarios_stations.first.id, oid: organisation.id)
      expect(response).to have_http_status(:ok)

      json = JSON.parse(response.body)
      expect(json.map { |ap| ap["id"] }).to include(plan.id)
    end

  it "returns plans when there is one layer, multiple stations, and each station has multiple scenarios" do
    plans.each do |plan|
    create(:action_plan_trigger, action_plan: plan, layer: scenarios_stations.first)
    scenarios_stations.drop(1).each do |scenario|
      plan.action_plan_validity_triggers.create!(action_plan: plan, layer: scenario)
      end
    end
    get by_scenario_action_plans_url(
      format: :json,
      scenario_id: scenarios_stations.first.id,
      oid: organisation.id
    )

    expect(response).to have_http_status(:ok)

    json = JSON.parse(response.body)
    expect(json.map { |ap| ap["id"] }).to include(*plans.map(&:id))
  end
  
it "returns empty when no plans match the scenario" do
  unrelated_scenario = create(:scenario_layer, reference: reference, organisation: organisation)
  get by_scenario_action_plans_url(format: :json, scenario_id: unrelated_scenario.id, oid: organisation.id)
  expect(response).to have_http_status(:ok)
  json = JSON.parse(response.body)
  expect(json).to eq([])
end

end
end
