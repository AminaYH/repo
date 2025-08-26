class AddAttributionsToLayers < ActiveRecord::Migration[7.2]
  def up
    attributions = {
      ign: '<a href="https://www.ign.fr/" target="_blank">IGN</a>',
      georisques: '<a href="https://www.georisques.gouv.fr/" target="_blank">Géorisques</a>',
      brgm: '<a href="https://www.brgm.fr/" target="_blank">BRGM</a>',
      syndicat_marne_vive: '<a href="https://www.marne-vive.com/" target="_blank">Syndicat Marne Vive</a>',
      vigicrues: '<a href="https://www.vigicrues.gouv.fr/" target="_blank">Vigicrues</a>',
      bluemapping: '<a href="https://bluemapping.com/" target="_blank">Bluemapping</a>',
      insee: '<a href="https://www.insee.fr/" target="_blank">Insee</a>',
      prolog: '<a href="https://www.prolog-ingenierie.com/" target="_blank">Prolog Ingénierie</a>',
      siba: '<a href="https://www.enedis.fr/" target="_blank">SIBA</a>',
      enedis: '<a href="https://www.enedis.fr/" target="_blank">Enedis</a>',
      siapp: '<a href="https://www.siaap.fr/" target="_blank">SIAPP</a>',
      osm: '<a href="https://www.openstreetmap.org/" target="_blank">© OpenStreetMap</a>',
      sombre: '<a href="https://carto.com/" target="_blank">Carto</a>',
      ortho: '<a href="https://www.ign.fr/" target="_blank">IGN</a>'
    }

    dictionary = {
      ign: [
        "ADRESSE_BAN.shp",
        "BATIMENT.shp",
        "COMMUNE.shp",
        "DEPARTEMENT.shp",
        "EPCI.shp",
        "EQUIPEMENT_DE_TRANSPORT.shp",
        "IRIS_GE.shp",
        "POSTE_DE_TRANSFORMATION.shp",
        "STEP.shp",
        "SURFACE_HYDROGRAPHIQUE.shp",
        "TA_RGEALTI_FR_LAMB93.shp",
        "TRONCON_DE_ROUTE.shp",
        "TRONCON_DE_VOIE_FERREE.shp",
        "ZONE_D_ACTIVITE_OU_D_INTERET.shp"
      ],
      georisques: [
        "ExpoArgile_Fxx_L93.shp",
        "InstallationsClassees.shp",
        "n_iso_ht_01_01for_s.shp",
        "n_iso_ht_01_02moy_s.shp",
        "n_iso_ht_01_04fai_s.shp",
        "n_iso_ht_02_01for_s.shp",
        "n_iso_ht_02_02moy_s.shp",
        "n_iso_ht_02_04fai_s.shp",
        "n_iso_ht_03_01for_s.shp",
        "n_iso_ht_03_02moy_s.shp",
        "n_iso_ht_03_04fai_s.shp"
      ],
      brgm: [
        "Mean_Hmax_3.0-3.1_Arcachon_poly_final.shp",
        "Mean_Hmax_3.0-3.1_Biganos.shp",
        "Mean_Hmax_3.0-3.1_LaTeste_poly.shp",
        "Mean_Hmax_3.0-3.1_Lanton.shp",
        "Mean_Hmax_3.0-3.1_LeTeich_Poly.shp",
        "Mean_Hmax_3.0-3.1_LegeNord_poly.shp",
        "Mean_Hmax_3.0-3.1_LegeSud.shp",
        "Mean_Hmax_3.1-3.2_Arcachon_poly_final.shp",
        "Mean_Hmax_3.1-3.2_Biganos.shp",
        "Mean_Hmax_3.1-3.2_LaTeste_poly.shp",
        "Mean_Hmax_3.1-3.2_Lanton.shp",
        "Mean_Hmax_3.1-3.2_LeTeich_Poly.shp",
        "Mean_Hmax_3.1-3.2_LegeNord_poly.shp",
        "Mean_Hmax_3.1-3.2_LegeSud.shp",
        "Mean_Hmax_3.1_Andernos.shp",
        "Mean_Hmax_3.1_Ares.shp",
        "Mean_Hmax_3.1_GujanMestras.shp",
        "Mean_Hmax_3.2-3.3_Arcachon_poly_final.shp",
        "Mean_Hmax_3.2-3.3_Biganos.shp",
        "Mean_Hmax_3.2-3.3_LaTeste_poly.shp",
        "Mean_Hmax_3.2-3.3_Lanton.shp",
        "Mean_Hmax_3.2-3.3_LeTeich_Poly.shp",
        "Mean_Hmax_3.2-3.3_LegeNord_poly.shp",
        "Mean_Hmax_3.2-3.3_LegeSud.shp",
        "Mean_Hmax_3.2_Andernos.shp",
        "Mean_Hmax_3.2_Ares.shp",
        "Mean_Hmax_3.2_GujanMestras.shp",
        "Mean_Hmax_3.3-3.4_Arcachon_poly_final.shp",
        "Mean_Hmax_3.3-3.4_Biganos.shp",
        "Mean_Hmax_3.3-3.4_LaTeste_poly.shp",
        "Mean_Hmax_3.3-3.4_Lanton.shp",
        "Mean_Hmax_3.3-3.4_LeTeich_Poly.shp",
        "Mean_Hmax_3.3-3.4_LegeNord_poly.shp",
        "Mean_Hmax_3.3-3.4_LegeSud.shp",
        "Mean_Hmax_3.3_Andernos.shp",
        "Mean_Hmax_3.3_Ares.shp",
        "Mean_Hmax_3.3_GujanMestras.shp",
        "Mean_Hmax_3.4-3.5_Arcachon_poly_final.shp",
        "Mean_Hmax_3.4-3.5_Biganos.shp",
        "Mean_Hmax_3.4-3.5_LaTeste_poly.shp",
        "Mean_Hmax_3.4-3.5_Lanton.shp",
        "Mean_Hmax_3.4-3.5_LeTeich_Poly.shp",
        "Mean_Hmax_3.4-3.5_LegeNord_poly.shp",
        "Mean_Hmax_3.4-3.5_LegeSud.shp",
        "Mean_Hmax_3.4_Andernos.shp",
        "Mean_Hmax_3.4_Ares.shp",
        "Mean_Hmax_3.4_GujanMestras.shp",
        "Mean_Hmax_3.5-3.6_Arcachon_poly_final.shp",
        "Mean_Hmax_3.5-3.6_Biganos.shp",
        "Mean_Hmax_3.5-3.6_LaTeste_poly.shp",
        "Mean_Hmax_3.5-3.6_Lanton.shp",
        "Mean_Hmax_3.5-3.6_LeTeich_Poly.shp",
        "Mean_Hmax_3.5-3.6_LegeNord_poly.shp",
        "Mean_Hmax_3.5-3.6_LegeSud.shp",
        "Mean_Hmax_3.5_Andernos.shp",
        "Mean_Hmax_3.5_Ares.shp",
        "Mean_Hmax_3.5_GujanMestras.shp",
        "Mean_Hmax_3.6-3.7_Arcachon_poly_final.shp",
        "Mean_Hmax_3.6-3.7_Biganos.shp",
        "Mean_Hmax_3.6-3.7_LaTeste_poly.shp",
        "Mean_Hmax_3.6-3.7_Lanton.shp",
        "Mean_Hmax_3.6-3.7_LeTeich_Poly.shp",
        "Mean_Hmax_3.6-3.7_LegeNord_poly.shp",
        "Mean_Hmax_3.6-3.7_LegeSud.shp",
        "Mean_Hmax_3.6_Andernos.shp",
        "Mean_Hmax_3.6_Ares.shp",
        "Mean_Hmax_3.6_GujanMestras.shp",
        "Mean_Hmax_3.7-3.8_Arcachon_poly_final.shp",
        "Mean_Hmax_3.7-3.8_Biganos.shp",
        "Mean_Hmax_3.7-3.8_LaTeste_poly.shp",
        "Mean_Hmax_3.7-3.8_Lanton.shp",
        "Mean_Hmax_3.7-3.8_LeTeich_Poly.shp",
        "Mean_Hmax_3.7-3.8_LegeNord_poly.shp",
        "Mean_Hmax_3.7-3.8_LegeSud.shp",
        "Mean_Hmax_3.7_Andernos.shp",
        "Mean_Hmax_3.7_Ares.shp",
        "Mean_Hmax_3.7_GujanMestras.shp",
        "Mean_Hmax_3.8-3.9_Arcachon_poly_final.shp",
        "Mean_Hmax_3.8-3.9_Biganos.shp",
        "Mean_Hmax_3.8-3.9_LaTeste_poly.shp",
        "Mean_Hmax_3.8-3.9_Lanton.shp",
        "Mean_Hmax_3.8-3.9_LeTeich_Poly.shp",
        "Mean_Hmax_3.8-3.9_LegeNord_poly.shp",
        "Mean_Hmax_3.8-3.9_LegeSud.shp",
        "Mean_Hmax_3.8_Andernos.shp",
        "Mean_Hmax_3.8_Ares.shp",
        "Mean_Hmax_3.8_GujanMestras.shp",
        "Mean_Hmax_3.9-4.0_Arcachon_poly_final.shp",
        "Mean_Hmax_3.9-4.0_Biganos.shp",
        "Mean_Hmax_3.9-4.0_LaTeste_poly.shp",
        "Mean_Hmax_3.9-4.0_Lanton.shp",
        "Mean_Hmax_3.9-4.0_LeTeich_Poly.shp",
        "Mean_Hmax_3.9-4.0_LegeNord_poly.shp",
        "Mean_Hmax_3.9-4.0_LegeSud.shp",
        "Mean_Hmax_3.9_Andernos.shp",
        "Mean_Hmax_3.9_Ares.shp",
        "Mean_Hmax_3.9_GujanMestras.shp",
        "Mean_Hmax_4.0-4.1_Arcachon_poly_final.shp",
        "Mean_Hmax_4.0-4.1_Biganos.shp",
        "Mean_Hmax_4.0-4.1_LaTeste_poly.shp",
        "Mean_Hmax_4.0-4.1_Lanton.shp",
        "Mean_Hmax_4.0-4.1_LeTeich_Poly.shp",
        "Mean_Hmax_4.0-4.1_LegeNord_poly.shp",
        "Mean_Hmax_4.0-4.1_LegeSud.shp",
        "Mean_Hmax_4.0_Andernos.shp",
        "Mean_Hmax_4.0_Ares.shp",
        "Mean_Hmax_4.0_GujanMestras.shp",
        "Mean_Hmax_4.1_Andernos.shp",
        "Mean_Hmax_4.1_Ares.shp",
        "Mean_Hmax_4.1_GujanMestras.shp"
      ],
      syndicat_marne_vive: [
        "STATION_SMV.shp"
      ],
      vigicrues: [
        "StaEntVigiCru_FXX-shp.shp",
        "Courcelles_ZICH4050.shp",
        "Courcelles_ZICH4500.shp",
        "Courcelles_ZICH4850.shp",
        "Fesches_ZICH4200.shp",
        "Fesches_ZICH4500.shp",
        "Fesches_ZICH5200.shp",
        "Mathay_ZICH4050.shp",
        "Mathay_ZICH4800.shp",
        "mathay_ZICH5350.shp",
        "VCharmont_ZICH3600.shp",
        "VCharmont_ZICH4500.shp",
        "VCharmont_ZICH4800.shp",
        "Voujeaucourt_ZICH5250.shp",
        "Voujeaucourt_ZICH6350.shp",
        "Voujeaucourt_ZICH7650.shp",
        "Voujeaucourt_ZIP4250.shp",
        "Voujeaucourt_ZIP4850.shp",
        "ZICH_7.500.shp",
        "ZICH_8.200.shp",
        "ZIP_5.600.shp",
        "ZIP_5.850.shp",
        "ZIP_6.450.shp",
        "ZIP_6.850.shp",
        "ZIP_6.900.shp",
        "ZIP_7.250.shp",
        "ZIP_7.300.shp",
        "ZIP_7.700.shp",
        "ZIP_8.000.shp",
        "Q10.shp",
        "Q100.shp",
        "Q1000.shp"
      ],
      bluemapping: [
        "bluemapping-2024-10-12-min5cm.shp",
        "ruissellement-91-10m.shp",
        "ruissellement-91.shp"
      ],
      insee: [
        "carreaux_1km_met.shp"
      ],
      prolog: [
        "ecoli.shp"
      ],
      siba: [
        "points_sorties.shp",
        "regards_visite_EU.shp",
        "canalisations_EU.shp",
        "Postes_pompage.shp"
      ],
      enedis: [
        "poste-electrique.shp",
        "position-geographique-des-poteaux-hta-et-bt.shp",
        "reseau-bt.shp",
        "reseau-hta.shp",
        "reseau-souterrain-bt.shp",
        "reseau-souterrain-hta.shp"
      ],
      siapp: [
        "scenario_r050_zich_nov22.shp",
        "scenario_r055_zich_nov22.shp",
        "scenario_r060_zich_SIAAP_nov22.shp",
        "scenario_r070_zich_SIAAP_nov22.shp",
        "scenario_r080_zich_SIAAP_nov22.shp",
        "scenario_r085_zich_nov22.shp",
        "scenario_r090_zich_SIAAP_nov22.shp",
        "scenario_r100_zich_SIAAP_nov22.shp",
        "scenario_r105_zich_nov22.shp",
        "scenario_r115_zich_SIAAP_nov22.shp",
        "ZINI_zones_Cartoviz.shp"
      ]
    }

    filename_to_source = dictionary.each_with_object({}) do |(source, files), hash|
      files.each { |fname| hash[fname] = source }
    end

    Layer.reset_column_information

    Layer.imported.map do |layer|
      feature = layer.features.first
      next if feature.nil?
      next unless feature.has_attribute? "filename"

      filename = feature.filename
      next unless filename

      source = filename_to_source[filename]
      next unless source

      attribution = attributions[source]
      next unless attribution

      layer.update! attributions: attribution
    end

    target_names = %w[Ortho Sombre OSM]

    target_names.each do |name|
      key = name.downcase.to_sym
      attribution = attributions[key]
      next unless attribution

      Layer.where(name: name).find_each do |layer|
        layer.update! attributions: attribution
        puts "Updated layer ##{layer.id} (#{layer.name}) with attribution: #{key}"
      end
    end
  end

  def down
    Layer.update_all attributions: nil
  end
end
