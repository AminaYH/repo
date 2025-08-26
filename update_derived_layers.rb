layer_source = LayerSource.find_or_create_by name: "Derived layer"

    execute_sql! "SET statement_timeout TO '3min';"
    Organisation.all.find_each do |organisation|
      if organisation.layers.find_by name: "Tronçons de route"
        troncons = organisation.layers.find_by name: "Tronçons de route"
        troncons.update(paint: {
          "line-width": ["step", ["zoom"], 2, 14, %w[get largeur]],
          "line-color": "rgba(255,255,255)",
          "line-opacity": 0.15
        })
        layer = organisation.layers.find_by name: "Axes routiers"
        next unless layer

        original_layer_id = troncons.id
        layer.update(layer_source:, original_layer_id:) # , label_format: "%{toponyme}"

        LayerManager.refresh_tegola layer
      end
    end