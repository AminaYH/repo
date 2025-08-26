import React, { useMemo } from "react";
import PropTypes from "prop-types";
import LayerControlList from "./LayerControl/LayerControlList";
import ScenarioControlList from "./LayerControl/ScenarioControlList";

export const LAYER_TYPES = [
  // { name: 'background', label: 'Fonds de carte', icon: <i className="fas fa-globe menu-icon" /> },
  {
    name: "stake",
    label: "Enjeux",
    icon: <i className="fas fa-map-marker-alt menu-icon" />,
    expanded: true,
  },
  // { name: 'dynamic', label: 'Données dynamiques', icon: <i className="fas fa-hourglass-start menu-icon" /> },
  // { name: 'static', label: 'Données statiques', icon: <i className="fas fa-image menu-icon" /> },
  //{ name: 'provider', label: 'Données référentes', icon: <i className="fas fa-ruler-vertical menu-icon" /> },
  // { name: 'scenario', label: 'Couches scénarios', icon: <i className="fas fa-film menu-icon" /> },
];

const LayerMenu = ({
  layers,
  layerAggregations,
  forecasts,
  scenarios,
  style,
  onChange,
  onChangeScenario,
}) => {
  const layerTypes = LAYER_TYPES.map((layerType) => ({
    ...layerType,
    layers: layers
      .concat(layerAggregations)
      .filter((layer) => layer["layerType"] === layerType.name),
  }));

  return (
    <div className="legend-group stakes">
      <h2>
        <i className="fas fa-map-marker-alt menu-icon"></i>Enjeux
      </h2>
      {layerTypes
        .filter(({ layers }) => layers.length)
        .map((layerType, index) => (
          <LayerControlList
            key={index}
            {...layerType}
            style={style}
            onChange={onChange}
            expanded={layerType.expanded}
          />
        ))}
    </div>
  );
};

LayerMenu.propTypes = {
  layers: PropTypes.arrayOf(
    PropTypes.shape({
      layerType: PropTypes.string.isRequired,
      id: PropTypes.string.isRequired,
    }),
  ).isRequired,
};

export default LayerMenu;
