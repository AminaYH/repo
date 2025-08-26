# frozen_string_literal: true

class SeedDepartementJob < ApplicationJob
  queue_as :seed

  BDTOPO_PROJECTION = "EPSG:2154"
  BDTOPO_URL = "https://geoservices.ign.fr/bdtopo"
  ATTRIBUTIONS = '<a href="https://www.ign.fr/" target="_blank">IGN</a>'
  ENEDIS_URL = "https://data.enedis.fr/pages/cartographie-des-reseaux-contenu/"
  ROAD_NAME = "Tronçons de route"
  MAJOR_ROAD_NAME = "Axes routiers"
  BUILDING_NAME = "Bâtiments"
  DISTRICT_NAME = "Quartier d'habitation"
  POPULATION_NAME = "Recensement de la population"
  FLOOD_PAINT = {
    "fill-color":
      [
        "case",
        ["<", %w[get h_min], 50],
        "#94ecff",
        ["<", %w[get h_min], 100],
        "#6fb5e1",
        ["<", %w[get h_min], 150],
        "#4a7fc3",
        ["<", %w[get h_min], 200],
        "#2548a5",
        [">=", %w[get h_min], 200],
        "#001287",
        "transparent"
      ]
  }.freeze

  FLOOD_DISPLAY_INTERVALS = [
    {from: -999, to: 0, color: "#770C4E"},
    {from: 0, to: 3, color: "#FF0000"},
    {from: 3, to: 6, color: "#FF9900"},
    {from: 6, to: 12, color: "#FFCC00"},
    {from: 12, to: 24, color: "#FFFF00"},
    {from: 24, to: 48, color: "#FFFFB9"},
    {from: 48, to: 999, color: "#FFFFFF"}
  ].freeze

  def perform seed_params
    Rails.logger.debug seed_params
    skip = seed_params[:skip]
    only = seed_params[:only]
    parallel = seed_params[:parallel] || 1

    data_root = seed_params[:data_root]

    if seed_params[:epci_id]
      epci = Organisation.public_org.layers.find_by(name: "EPCI").features.find seed_params[:epci_id]
    elsif seed_params[:epci]
      epci = Organisation.public_org.layers.find_by(name: "EPCI").features.find_by nom: seed_params[:epci]
    else
      dpt = Organisation.public_org.layers.find_by(name: "Départements").features.find_by nom: seed_params[:name]
      if seed_params[:download_bdtopo]
        BdtopoService.download_departement seed_params[:dpt], data_root: seed_params[:data_root]
      end
    end
    if epci
      seed_params[:name] = epci.nom unless seed_params[:name]
      data_root ||= File.join BdtopoService::SEED_ROOT, epci.nom
      FileUtils.mkdir_p data_root
      BdtopoService.download_epci(epci.ogc_fid, data_root:) if seed_params[:download_bdtopo]
    end

    center = seed_params[:center]

    if center.blank?
      fail ArgumentError("Center cannot be inferred and must be specified") unless epci && epci.center

      c = epci.center.split
      center = {lat: c[1].to_f, lon: c[0].to_f, zoom: 10}
    end

    organisation = if seed_params[:organisation_id]
                     Organisation.find seed_params[:organisation_id]
                   else
                     create_organisation seed_params[:name]
                   end
    if seed_params[:email] && seed_params[:password]
      create_basic_user seed_params[:email], seed_params[:password], organisation
    end

    stations = create_forecastable_model organisation, (epci || dpt)
    station = stations.features.find_by cdstationh: seed_params[:station]
    if station && seed_params[:station_height]
      station.altiref = seed_params[:station_height]
      station.save
    end

    BdtopoService.import_bd_topo_files "#{data_root}/**/BDTOPO", organisation, only, skip, parallel, epci
    if seed_params[:third_party]
      seed_params[:third_party].each do |tp|
        LayerSeedService.import_thirdparty_files "#{data_root}/#{tp[:folder]}/",
                                                 tp[:config],
                                                 tp[:proj],
                                                 organisation,
                                                 parallel,
                                                 epci
      end
    end
    create_map organisation, center
    create_districts_layer organisation, (epci || dpt), seed_params[:population]
    apply_population_estimates organisation, (epci || dpt)
    apply_routing_service organisation
    TegolaRefresher.perform_later nil, organisation.workspace

    import_zich "#{data_root}/ZICH/",
                organisation,
                station,
                parallel,
                seed_params[:zich_naming_fn],
                seed_params[:multi_stations]
    evaluate_threats organisation, parallel

    SeederFakeService.generate_fake_contacts organisation, seed_params[:fake_contacts], parallel
    SeederFakeService.generate_fake_assets organisation, seed_params[:fake_assets], parallel
    SeederFakeService.generate_fake_vehicles organisation, seed_params[:fake_vehicles], parallel
    SeederFakeService.generate_fake_shelters organisation, seed_params[:fake_shelters], parallel

    user = User.find seed_params[:requester_id]
    NotificationsMailer.with(user:, organisation:).seed_complete.deliver_later if user
  rescue StandardError => error
    Rails.logger.error error
    error.backtrace.each { |line| Rails.logger.error line }
    user = User.find seed_params[:requester_id]
    NotificationsMailer.with(user:, organisation: nil, error: error.full_message).seed_complete.deliver_later if user
  end

  def create_organisation name
    return Organisation.find_by name: name if Organisation.find_by(name:).present?

    Organisation.create! name:
  end

  def create_basic_user email, password, organisation
    return User.find_by email: email, organisation: organisation if User.find_by(email:, organisation:).present?

    user = User.create! username: email, password:, email:, organisation:, confirmed_at: Time.zone.now
    user.add_role "user"
    user.add_role :admin
    user
  end

  def create_map organisation, center
    latitude = 48
    longitude = 4
    default_zoom = 11
    if center
      latitude = center[:lat] || latitude
      longitude = center[:lon] || longitude
      default_zoom = center[:zoom] || default_zoom
    end
    map = Map.create(name: organisation.name, longitude:, latitude:, default_zoom:, organisation:)
    map.layers = Organisation.public_org.layers.background.all + organisation.layers.where(is_visible_by_default: true)
    map.save
  end

  def create_districts_layer organisation, bounds, population
    iris = Organisation.public_org.layers.find_by name: "IRIS"
    layer = iris.duplicate! DISTRICT_NAME, organisation, bounds, -50, "city", true
    layer.layer_type = LayerType.stake
    layer.save

    buildings = organisation.layers.find_by name: BUILDING_NAME

    if population
      population_by_home = population.to_f / buildings.features.sum(:nb_logts)
      organisation.update(population_by_home:)

      layer.features.each do |district|
        res = execute_sql! %(
          SELECT SUM(nb_logts) AS logts
          FROM #{layer.sql_table_with_schema} d
          JOIN #{buildings.sql_table_with_schema} b
          ON ST_Contains(d.wkb_geometry, b.wkb_geometry)
          AND d.ogc_fid = #{district.ogc_fid}
        )
        nb_logts = res.first["logts"]
        district.configuration.update(affected_population: - (nb_logts * population_by_home).to_i) if nb_logts
      end
    end

    execute_sql! "ALTER TABLE #{buildings.sql_table_with_schema} ADD COLUMN building_type varchar"
    execute_sql! %(UPDATE #{buildings.sql_table_with_schema}
      SET building_type=CASE
          WHEN (usage1='Résidentiel' OR usage2='Résidentiel') AND nb_etages>7
              THEN 'skyscraper'
          WHEN (usage1='Résidentiel' OR usage2='Résidentiel') AND nb_logts>1
              THEN 'group_housing'
          WHEN  usage1='Industriel' OR usage2='Industriel' OR usage1='Agricole' OR usage2='Agricole'
              THEN 'industrial_agricultural'
          WHEN  usage1='Commercial et services' OR usage2='Commercial et services' OR usage1='Sportif' OR usage2='Sportif'  OR usage1='Religieux' OR usage2='Religieux'
              THEN 'public_access'
          WHEN (usage1='Résidentiel' OR usage2='Résidentiel')
              THEN 'individual_housing'
          ELSE 'other' END
    )

    layer.features.compute_column "commune", "varchar", "nom_com"
  end

  def import_zich data_root, organisation, station, parallel = 1, name_transform_fn = nil, multi_stations = false
    return ZichService.import_zich_vigicrues organisation unless File.exist? data_root

    return ZichService.import_zich organisation, data_root, station, parallel, name_transform_fn unless multi_stations

    Dir.glob("#{data_root}/*").select { |f| File.directory?(f) }
       .each do |station_root|
      station = organisation.layers.provider.first.features.find_by cdstationh: File.basename(station_root)

      ZichService.import_zich organisation, station_root, station, parallel, name_transform_fn
    end

    organisation.scenario.each { |scenario| scenario.features.conform_geometry! }
  end

  def evaluate_threats organisation, parallel
    scenarii = organisation.layers.scenario.order :id

    Parallel.each scenarii, in_processes: parallel do |scenario|
      ThreatsEvaluatorService.evaluate_scenario scenario
    end
  end

  def create_forecastable_model organisation, bounding_feature
    organisation.forecastable_models.where(name: "Crue").destroy_all

    all_stations = Organisation.public_org.layers.find_by name: "Station Vigicrue"
    stations = organisation.layers.find_by name: "Station Vigicrue"
    stations ||= all_stations.duplicate! "Station Vigicrue", organisation, bounding_feature, 10000, "chart-line"
    forecastable_model = organisation.forecastable_models.create!(
      name: "Crue",
      forecasted_type: stations.feature_class_name,
      attribute_name: "lbstationh",
      variable_name: "Hauteur d'eau",
      type: ForecastableModel::UserDefined,
      time_intervals: (0..71).map { |i| {from: i, to: i + 1} },
      display_intervals: FLOOD_DISPLAY_INTERVALS,
      layer_paint: FLOOD_PAINT,
      functional_type: "map"
    )
    %W[optimiste m\u00E9diane pessimiste].each do |name|
      attr = {name:, forecastable_model:}
      ForecastAlternative.create! attr
    end
    LayerFeatureEvaluator::FloodFromScenario.create!(forecastable_model:)
    stations
  end

  def apply_population_estimates organisation, bounds
    return unless Organisation.public_org.layers.find_by name: POPULATION_NAME

    PopulationEstimatorService.estimate organisation, bounds
  end

  def apply_routing_service organisation
    svc = RoutingService.new organisation: organisation
    svc.prepare_routing_tables
  end
end
