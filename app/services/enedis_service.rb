module EnedisService
  module_function

  FEATURES = %w[
    poste-source
    reseau-souterrain-hta
    reseau-hta
    reseau-souterrain-bt
    reseau-bt
    poste-electrique
    position-geographique-des-poteaux-hta-et-bt
  ].freeze

  FIELDS = {
    "poste-electrique": "e_posteelectrique_id",
    "poste-source": "e_postesource_id",
    "position-geographique-des-poteaux-hta-et-bt": "e_potea_id"
  }.freeze

  def download_dpt name, dest_folder
    download(
      Organisation.public_org.layers.find_by(name: "Départements").features.select("ST_Transform(ST_Simplify(wkb_geometry,1000), 4326) AS geom").find_by(nom: name).geom, dest_folder
    )
  end

  def download_epci name, dest_folder
    download(
      Organisation.public_org.layers.find_by(name: "EPCI").features.select("ST_Transform(ST_Simplify(wkb_geometry,1000), 4326) AS geom").find_by(nom: name).geom, dest_folder
    )
  end

  def download geometry, dest_folder
    Dir.mkdir dest_folder unless File.exist? dest_folder # rubocop:disable Lint/NonAtomicFileOperation

    polygon = geometry.coordinates[0][0].map { |c| "(#{"%.4f" % c[1]},#{"%.4f" % c[0]})" }
                      .join ","
    FEATURES.each do |feature|
      fields = "geo_shape," + FIELDS[feature].to_s
      url = "https://data.enedis.fr/api/records/1.0/download/?geofilter.polygon=#{polygon}&rows=99000&format=shp&geo_simplify=false&geo_simplify_zoom=15&fields=#{fields}&dataset=#{feature}&timezone=Europe%2FBerlin&lang=fr"

      Rails.logger.info "Download #{feature} ... (#{url})"
      download_public_file_to_local url, File.join(dest_folder, feature + ".zip")
    end
  end
end
