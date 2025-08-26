class UpdateAxeRoutierLayerType < ActiveRecord::Migration[7.2]
  def up
    layer_source = LayerSource.find_or_create_by name: "Derived layer"

    execute_sql! "SET statement_timeout TO '3min';"
    Organisation.all.find_each do |organisation|
      if organisation.layers.find_by name: "Bâtiments"
        bati = organisation.layers.find_by name: "Bâtiments"
        bati.features.init_configurations
        bati.update label_format: "Bâtiment"
        LayerManager.refresh_tegola bati
      end
      if organisation.layers.find_by name: "Tronçons de route"
        troncons = organisation.layers.find_by name: "Tronçons de route"
        troncons.features.init_configurations
        troncons.paint = {
          "line-width": ["step", ["zoom"], 2, 14, %w[get largeur]],
          "line-color": "rgba(255,255,255)",
          "line-opacity": 0.15
        }
        troncons.update label_format: "Tronçon de route"
        layer = organisation.layers.find_by name: "Axes routiers"
        LayerManager.refresh_tegola troncons
        next unless layer

        original_layer_id = troncons.id
        layer.update(layer_source:, original_layer_id:) # , label_format: "%{toponyme}"

        LayerManager.refresh_tegola layer
      end
    end
  end
end
