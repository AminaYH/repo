# frozen_string_literal: true

Soit(/^une carte "([^"]*)"$/) { |name| Map.create! name: name }

Quand(/^je visualise la carte "([^"]*)"$/) do |name|
  map = Map.find_by name: name
  visit map_path map
end

Alors(/^je vois la couche "([^"]*)" sur la carte "([^"]*)"$/) do |_couche, carte|
  map = Map.find_by name: carte
  visit map
end
