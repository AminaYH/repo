# frozen_string_literal: true

# Service to import zich result
module SeederFakeService
  module_function

  FAKE_ASSETS_TYPES = [
    "Pompe à eau",
    "Sacs de sable",
    "Générateur électrique",
    "Talky-walky",
    "Bateau gonflable",
    "Tente",
    "Kit de premiers secours",
    "Combinaison étanche",
    "Drone de surveillance"
  ].freeze
  FAKE_VEHICLES_MODELS = [
    "Mercedes-Benz Sprinter",
    "Ford Transit",
    "Renault Master",
    "Iveco Daily",
    "Volkswagen Transporter",
    "Peugeot Boxer",
    "Citroën Jumper",
    "Scania Touring",
    "MAN Lion's Coach",
    "Dacia Dokker"
  ].freeze
  LICENSES_TYPES = ["Permis B", "Poid-lourd"].freeze
  FUELS_TYPES = %w[Diesel Essence Electrique Hybride].freeze
  SHELTER_SERVICES_TYPES = ["Sécurité", "Soins médicaux", "Alimentation", "Activités pour enfants"].freeze

  def generate_fake_contacts organisation, amount, parallel
    return if amount.nil?

    Parallel.each (0..amount), in_processes: parallel do |_ix|
      organisation.contacts.create!(
        first_name: Faker::Name.first_name,
        last_name: Faker::Name.last_name,
        title: rand(6) < 4 ? Faker::Job.title : "",
        phone: rand(10) < 9 ? Faker::PhoneNumber.phone_number : "",
        alt_phone: rand(10) < 1 ? Faker::PhoneNumber.phone_number : "",
        email: rand(10) < 7 ? Faker::Internet.email : "",
        tags: [] + (rand(10) < 4 ? ["Personne âgée"] : []) + (rand(10) < 1 ? ["Handicap"] : []) + (rand(100) < 8 ? ["Non francophone"] : []) + (rand(100) < 3 ? ["Sourd"] : []) + (rand(100) < 3 ? ["Aveugle"] : [])
      )
    end
  end

  def generate_fake_assets organisation, amount, parallel
    return if amount.nil?

    Parallel.each (0..amount), in_processes: parallel do |_ix|
      location = if rand(10) < 7
                   organisation.layers.adress.first.feature_class
                 else
                   (rand(10) < 7 ? organisation.layers.find_by(name: "Administratif & militaire").feature_class : nil)
                 end
      organisation.assets.create!(
        asset_type: FAKE_ASSETS_TYPES.sample,
        identifier: rand(6) < 4 ? Faker::Vehicle.vin[rand(10)..] : "",
        comment: rand(6) < 4 ? Faker::Lorem.sentence : "",
        hazard_limitation: rand(10) < 3 ? Faker::Measurement.metric_height : "",
        location_type: location.nil? || location.first.nil? ? nil : location.name,
        location_id: location.nil? || location.first.nil? ? nil : location.order("RANDOM()").first.id
      )
    end
  end

  def generate_fake_vehicles organisation, amount, parallel
    return if amount.nil?

    Parallel.each (0..amount), in_processes: parallel do
      location = if rand(10) < 5
                   organisation.layers.adress.first.feature_class
                 else
                   organisation.layers.find_by(name: "Administratif & militaire").feature_class
                 end
      organisation.vehicles.create!(
        name: FAKE_VEHICLES_MODELS.sample,
        hazard_limitation: rand(10) < 7 ? (rand(10..70).to_s + "cm") : "",
        plate_number: rand(6) < 5 ? Faker::Vehicle.vin[rand(10)..] : "",
        comment: rand(6) < 2 ? Faker::Lorem.sentence : "",
        location_type: location.nil? || location.first.nil? ? nil : location.name,
        location_id: location.nil? || location.first.nil? ? nil : location.order("RANDOM()").first.id,
        license_required: LICENSES_TYPES.sample,
        fuel: FUELS_TYPES.sample,
        passengers: rand(1..10),
        range: rand(50..800)
      )
    end
  end

  def generate_fake_shelters organisation, amount, parallel
    return if amount.nil?

    Parallel.each (0..amount), in_processes: parallel do
      location = if rand(10) < 5
                   organisation.layers.find_by(name: "Enseignement / sciences").feature_class
                 else
                   organisation.layers.find_by(name: "Sport").feature_class
                 end
      accommodation_capacity = rand 50..400
      meal_capacity = rand 50..400

      facilities = [
        {name: "Lits", number: accommodation_capacity},
        {name: "Couvertures", number: accommodation_capacity},
        {name: "WC", number: accommodation_capacity / 50.to_i},
        {name: "Douches", number: accommodation_capacity / 50.to_i},
        {name: "Cuisines", number: meal_capacity / 100.to_i}
      ]
      organisation.shelters.create!(
        location_type: location.nil? || location.first.nil? ? nil : location.name,
        location_id: location.nil? || location.first.nil? ? nil : location.order("RANDOM()").first.id,
        facilities:,
        services: (1..rand(10)).map { SHELTER_SERVICES_TYPES.sample }
                               .uniq,
        accommodation_capacity:,
        meal_capacity:
      )
    end
  end
end
