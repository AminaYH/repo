# frozen_string_literal: true

class SeedEpciJob < ApplicationJob
  queue_as :seed

  BDTOPO_PROJECTION = "EPSG:2154"
  BDTOPO_URL = "https://geoservices.ign.fr/bdtopo"
  ATTRIBUTIONS = '<a href="https://www.ign.fr/" target="_blank">IGN</a>'
  BDTOPO_ROOT = "/bdtopo_data/"
  FAKE_CONTACTS_AMOUNT = 300
  FAKE_ASSETS_AMOUNT = 100
  FAKE_ASSETS_TYPES = [
    "Pompe à eau",
    "Sacs de sable",
    "Générateur électrique",
    "Talky-walky",
    "Bateau gonflable",
    "Tente",
    "Kit de premiers secours",
    "Combinaison étanche",
    "Drone de surveillance",
    "Camionette"
  ].freeze

  def perform seed_params
    Rails.logger.debug seed_params
    epci = Organisation.public_org.layers.find_by(name: "EPCI").features.find_by nom: seed_params[:epci]
    organisation = create_organisation epci.nom
    data_root = seed_params[:data_root]
    create_basic_user seed_params[:email], seed_params[:password], organisation
    import_bd_topo_files "#{data_root}/BDTOPO/", organisation, epci
    import_ban "#{data_root}/Adresse.zip", organisation, epci
    import_zich "#{data_root}/ZICH/", organisation
    create_map organisation, epci
    evaluate_features organisation
    generate_fake_contacts organisation if seed_params[:fake_contacts]
    generate_fake_assets organisation if seed_params[:fake_assets]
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

  def create_map organisation, _epci
    map = Map.create(name: organisation.name, longitude: 4, latitude: 48, default_zoom: 11, organisation:)
    map.layers = Organisation.public_org.layers.background.all + organisation.layers.where(is_visible_by_default: true)
    map.save
  end

  def import_bd_topo_files data_root, organisation, epci
    iris = Organisation.public_org.layers.find_by name: "IRIS"

    layers_conf = JSON.parse File.read("db/seeds/bd_topo/dbtopo.json")
    layer_source = LayerSource.where(name: "TileMVT").first
    child_layer_src = LayerSource.find_by name: "Child layer"
    schema = organisation.workspace
    Dir.glob "#{data_root}/**/*.shp" do |data_path|
      Rails.logger.info "working on: #{data_path}..."
      filename = File.basename data_path
      name = File.basename filename, ".shp"

      layer_conf = layers_conf[name]
      next if layer_conf.nil?

      fa_icon = layer_conf["icon"]
      label_format = layer_conf["label_format"]
      literal_name = layer_conf["name"]
      geometry_type = layer_conf["geometry_type"]
      paint = layer_conf["paint"] or {}

      zfpath = Rails.root.join "/tmp", "#{name}.zip"

      layer_type = LayerType.find_by name: layer_conf["type"]
      Zip::File.open zfpath, Zip::File::CREATE do |zipfile|
        Dir.glob "#{File.dirname data_path}/#{name}.*" do |tozip|
          zipfile.add File.basename(tozip), tozip
        rescue Zip::EntryExistsError
          Rails.logger.debug "Attempt to double add #{tozip}"
        end
      end

      file_io = File.open zfpath, "r"

      layer = Layer.new(
        name: literal_name,
        organisation:,
        layer_type:,
        layer_source:,
        geometry_type:,
        is_imported: true,
        projection: BDTOPO_PROJECTION,
        source_url: BDTOPO_URL,
        attributions: ATTRIBUTIONS,
        fa_icon:,
        is_visible_by_default: layer_conf["type"] != "static",
        force_sync_jobs: true,
        schema:,
        workspace: schema,
        skip_geoserver_management: true,
        paint:,
        label_format:
      )
      layer.shapefile.attach io: file_io, filename: "#{name}.zip"
      layer.save!

      # --------------------------------
      # Wait for layers to be imported
      # --------------------------------
      wait_statuses = %I[pending working]
      Timeout.timeout 60 * 20 do # Wait 5 minutes for layer data to be imported
        sleep 1 until wait_statuses.all? { |state| Resque.info[state].zero? }
      end
      layer.save
      sleep 2 # Wait for layer to be imported, including its icon

      file_io.close
      File.delete zfpath

      if layer_conf["features"]
        layer_conf["features"].each do |ft|
          ft["column_name"] = ft["attribute_name"]
          layer.feature_public_displays.create! ft
        end
      end

      layer.feature_class.cleanup_geometry!
      layer.feature_class.add_center_and_bounds

      layer.features.destroy_outside! epci
      layer.features.generate_column "commune", iris, "nom_com"
      next if layer_conf["children"].nil?

      layer_conf["children"].each do |child_layer_conf|
        layer_type = LayerType.find_by name: child_layer_conf["type"]
        fa_icon = child_layer_conf["icon"]
        literal_name = child_layer_conf["name"]
        geometry_type = child_layer_conf["geometry_type"]
        paint = child_layer_conf["paint"] or {}
        label_format = child_layer_conf["label_format"]
        parent_filter = child_layer_conf["parent_filter"]

        child_layer = Layer.create!(
          name: literal_name,
          organisation:,
          original_layer: layer,
          parent_filter:,
          layer_type:,
          layer_source: child_layer_src,
          geometry_type:,
          is_imported: false,
          projection: BDTOPO_PROJECTION,
          source_url: BDTOPO_URL,
          fa_icon:,
          is_visible_by_default: true,
          schema:,
          workspace: schema,
          skip_geoserver_management: true,
          paint:,
          label_format:
        )

        next unless child_layer_conf["features"]

        child_layer_conf["features"].each do |ft|
          ft["column_name"] = ft["attribute_name"]
          child_layer.feature_public_displays.create! ft
        end
      end
    end
  end

  def import_ban filepath, organisation, epci
    layer_conf = JSON.parse File.read("db/seeds/bd_topo/ban.json")

    name = layer_conf["name"]
    fa_icon = layer_conf["icon"]
    label_format = layer_conf["label_format"]
    geometry_type = layer_conf["geometry_type"]
    paint = layer_conf["paint"] or {}
    layer_type = LayerType.find_by name: layer_conf["type"]
    layer_source = LayerSource.where(name: "TileMVT").first
    schema = organisation.workspace

    zfpath = filepath
    file_io = File.open zfpath, "r"

    layer = Layer.new(
      name:,
      organisation:,
      layer_type:,
      layer_source:,
      geometry_type:,
      is_imported: true,
      projection: BDTOPO_PROJECTION,
      source_url: BDTOPO_URL,
      attributions: ATTRIBUTIONS,
      fa_icon:,
      is_visible_by_default: false,
      force_sync_jobs: true,
      schema:,
      workspace: schema,
      skip_geoserver_management: true,
      paint:,
      label_format:
    )
    layer.shapefile.attach io: file_io, filename: "#{name}.zip"
    layer.save!

    # --------------------------------
    # Wait for layers to be imported
    # --------------------------------
    wait_statuses = %I[pending working]
    Timeout.timeout 60 * 20 do # Wait 5 minutes for layer data to be imported
      sleep 1 until wait_statuses.all? { |state| Resque.info[state].zero? }
    end
    layer.save
    sleep 2 # Wait for layer to be imported, including its icon

    file_io.close

    if layer_conf["features"]
      layer_conf["features"].each do |ft|
        ft["column_name"] = ft["attribute_name"]
        layer.feature_public_displays.create! ft
      end
    end

    layer.feature_class.cleanup_geometry!
    layer.feature_class.add_center_and_bounds

    layer.features.destroy_outside! epci
  end

  def import_zich data_root, organisation
    Dir.glob "#{data_root}/**/*.shp" do |data_path|
      Rails.logger.info "working on: #{data_path}..."
      filename = File.basename data_path
      name = File.basename filename, ".shp"

      parts = filename.split "_"
      risq = parts[1]

      fa_icon = "water"
      literal_name = "ZICH_#{risq}"
      geometry_type = "fill"
      paint = {
        "fill-color": [
          "match",
          %w[
            get
            h_min
          ],
          0,
          "#94ecff",
          10,
          "#8ce1f9",
          20,
          "#85d6f3",
          30,
          "#7dcbed",
          40,
          "#76c0e7",
          50,
          "#6fb5e1",
          100,
          "#4a7fc3",
          150,
          "#2548a5",
          200,
          "#001287",
          "transparent"
        ],
        "fill-opacity": 0.2
      }
      layer_source = LayerSource.where(name: "TileMVT").first
      schema = organisation.workspace

      zfpath = Rails.root.join "/tmp", "#{name}.zip"

      layer_type = LayerType.find_by name: "scenario"
      Zip::File.open zfpath, Zip::File::CREATE do |zipfile|
        Dir.glob "#{File.dirname data_path}/#{name}.*" do |tozip|
          zipfile.add File.basename(tozip), tozip
        rescue Zip::EntryExistsError
          Rails.logger.debug "Attempt to double add #{tozip}"
        end
      end

      file_io = File.open zfpath, "r"

      layer = Layer.new(
        name: literal_name,
        organisation:,
        layer_type:,
        layer_source:,
        geometry_type:,
        is_imported: true,
        projection: BDTOPO_PROJECTION,
        source_url: BDTOPO_URL,
        fa_icon:,
        is_visible_by_default: false,
        force_sync_jobs: true,
        schema:,
        workspace: schema,
        skip_geoserver_management: true,
        paint:
      )
      layer.shapefile.attach io: file_io, filename: "#{name}.zip"
      layer.save!

      # --------------------------------
      # Wait for layers to be imported
      # --------------------------------
      wait_statuses = %I[pending working]
      Timeout.timeout 60 * 20 do # Wait 5 minutes for layer data to be imported
        sleep 1 until wait_statuses.all? { |state| Resque.info[state].zero? }
      end
      layer.save
      sleep 2 # Wait for layer to be imported, including its icon

      file_io.close
      File.delete zfpath

      layer.feature_class.cleanup_geometry!
      layer.feature_class.compute_column "h_min", "float", "haut_min*100"
      layer.feature_class.compute_column "h_max", "float", "haut_max*100"
    end
  end

  def evaluate_features organisation
    scenarii = organisation.layers.scenario.order :name
    stakes = organisation.layers.stake.map { |l| l.child? ? l.parent : l }
                         .uniq
    # existing = FeatureThreat.where(feature_type: layer.feature_class_name).distinct.pluck :scenario_id

    Parallel.each scenarii.to_a.product(stakes.to_a), in_processes: 4 do |sc, layer|
      # next if existing.include? sc.id # or sc.name != "ZICH_6000"

      Rails.logger.debug "Evaluating #{layer.feature_class_name} x #{sc.name}"

      # cnt = features.length
      # features.each_with_index do |ft, id|
      # p "#{layer.feature_class_name} x #{sc.name}: Feature #{ft[0]}: #{id}/#{cnt}"
      sql = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        --SELECT JSON_AGG(ROW(a.h, a.impacted_length)::length_impact) as details,
        SELECT JSON_AGG(ROW(a.h, a.impacted_area)::area_impact) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{sc.id} AS scenario_id
        FROM (
            SELECT b.ogc_fid, h_min as h, SUM(ST_Area(St_Intersection(b.wkb_geometry,z.wkb_geometry)) / St_area(b.wkb_geometry)) AS impacted_area
            -- SELECT b.ogc_fid, h_min as h, SUM(ST_length(St_Intersection(b.wkb_geometry,z.wkb_geometry))) AS impacted_length
            FROM #{layer.sql_table_with_schema} b
            JOIN #{sc.sql_table_with_schema} z ON  St_intersects(b.wkb_geometry,z.wkb_geometry)
            -- AND pos_sol<>'1'
            GROUP BY b.ogc_fid, h_min
        ) a GROUP BY ogc_fid HAVING COUNT(*) >0
      }
      execute_sql! sql
      # end
    end
  end

  def evaluate_route_features organisation, name
    scenarii = organisation.layers.scenario.order :name
    stakes = organisation.layers.where(name:)
    # existing = FeatureThreat.where(feature_type: layer.feature_class_name).distinct.pluck :scenario_id

    Parallel.each scenarii.to_a.product(stakes.to_a), in_processes: 4 do |sc, layer|
      # next if existing.include? sc.id # or sc.name != "ZICH_6000"

      Rails.logger.debug "Evaluating #{layer.feature_class_name} x #{sc.name}"

      # cnt = features.length
      # features.each_with_index do |ft, id|
      # p "#{layer.feature_class_name} x #{sc.name}: Feature #{ft[0]}: #{id}/#{cnt}"
      sql = %{
        INSERT INTO feature_threats(impact, created_at,updated_at, feature_type,feature_id,scenario_id)
        SELECT JSON_AGG(ROW(a.h, a.impacted_length)::length_impact) as details,
        --SELECT JSON_AGG(ROW(a.h, a.impacted_area)::area_impact) as details,
                NOW(), NOW(),
                '#{layer.feature_class_name}' as feature_type,
                ogc_fid AS feature_id,
                #{sc.id} AS scenario_id
        FROM (
            --SELECT b.ogc_fid, h_min as h, SUM(ST_Area(St_Intersection(b.wkb_geometry,z.wkb_geometry)) / St_area(b.wkb_geometry)) AS impacted_area
            SELECT b.ogc_fid, h_min as h, SUM(ST_length(St_Intersection(b.wkb_geometry,z.wkb_geometry))) AS impacted_length
            FROM #{layer.sql_table_with_schema} b
            JOIN #{sc.sql_table_with_schema} z ON  St_intersects(b.wkb_geometry,z.wkb_geometry)
            AND pos_sol<>'1'
            GROUP BY b.ogc_fid, h_min
        ) a GROUP BY ogc_fid HAVING COUNT(*) >0
      }
      execute_sql! sql
      # end
    end
  end

  def generate_fake_contacts organisation
    (0..FAKE_CONTACTS_AMOUNT).each do |_ix|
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

  def generate_fake_assets organisation
    (0..FAKE_ASSETS_AMOUNT).each do |_ix|
      location = if rand(10) < 7
                   organisation.layers.adress.first.feature_class
                 else
                   (rand(10) < 7 ? organisation.layers.find_by(name: "Administratif").feature_class : nil)
                 end
      organisation.assets.create!(
        asset_type: FAKE_ASSETS_TYPES.sample,
        identifier: rand(6) < 4 ? Faker::Vehicle.vin[rand(10)..] : "",
        comment: rand(6) < 4 ? Faker::Lorem.sentence : "",
        hazard_limitation: rand(10) < 3 ? Faker::Measurement.metric_height : "",
        location_type: location.nil? ? nil : location.name,
        location_id: location.nil? ? nil : location.order("RANDOM()").first.id
      )
    end
  end
end
