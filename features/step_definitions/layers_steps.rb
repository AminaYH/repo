# frozen_string_literal: true

Quand(/^je suis sur la page de gestion des couches$/) { visit "/layers" }

Quand(/^je clique sur "([^"]*)"$/) { |label| click_on label }

Quand(/^j'importe la couche suivante:$/) do |couches|
  couche = couches.hashes.first
  page.save_screenshot "screenshot.png"

  fill_in "layer[name]", with: couche["nom"]
  attach_file "layer[shapefile]", Rails.root.join("test/fixtures/files/#{couche["fichier"]}").to_s, make_visible: true
  click_on "commit"
end

Quand(/^il existe une couche de données "([^"]*)" avec les attributs suivants:$/) do |name, attributes|
  create(:layer, name: name, feature_attributes: attributes.hashes.map { |h| h["attribut"] })
end

Quand(/^la couche de données "([^"]*)" a une variable "([^"]*)"$/) do |layer_name, variable_name|
  layer = Layer.where(name: layer_name).first
  create :feature_variable, name: variable_name, layer: layer
end

Quand(/^la couche "([^"]*)" contient les entités suivantes :$/) do |layer_name, table|
  # pp table.hashes # table is a Cucumber::MultilineArgument::DataTable
  layer = Layer.where(name: layer_name).first
  layer.feature_class.create table.hashes
end
