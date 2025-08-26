# frozen_string_literal: true

Lorsque(/^je clique sur "([^"]*)" de la prévision "([^"]*)"$/) do |label, forecast_name|
  forecast = VariableForecast.where(name: forecast_name).first
  action = case label
             when "Ajouter un bulletin" then "add-bulletin"
           end
  click_on "forecast-#{forecast.id}-#{action}"
end

Lorsque(/^je remplis le tableau de prévisions avec les valeurs suivantes :$/) do |table|
  Rails.logger.debug table.hashes.inspect # table is a Cucumber::MultilineArgument::DataTable
end

Alors(/^le calcul$/) do
  pending # Write code here that turns the phrase above into concrete actions
end

Lorsque(/^je sélectionne le type de couche "([^"]*)"$/) do |layer_name|
  step "je sélectionne \"#{layer_name}\" dans \"layer_id\""
end

Lorsque(/^je sélectionne la variable "([^"]*)"$/) do |variable_name|
  step "je sélectionne \"#{variable_name}\" dans \"feature_variable_id\""
end

Alors(/^je vois la liste des types de prévisions suivante:$/) do |table|
  check_simple_table_data "#forecasts", table
end
