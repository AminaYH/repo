import React, { useEffect, useContext, useState } from "react";
import PropTypes from "prop-types";
import GeoJSON from "ol/format/GeoJSON";
import Vector from "ol/source/Vector";
import VectorLayer from "../layers/vector";
import { MapContext } from "../../Map";

const JSONLayer = ({ sourceUrl, features, ...other }) => {
  const map = useContext(MapContext);
  const [source, setSource] = useState();

  const setFeatures = (features) => {
    if (features) {
      setSource(
        new Vector({
          features: new GeoJSON().readFeatures(
            {
              type: "FeatureCollection",
              features,
            },
            {
              featureProjection: map.getView().getProjection(),
            },
          ),
        }),
      );
    }
  };
  useEffect(() => {
    if (sourceUrl) {
      fetch(sourceUrl)
        .then((response) => response.json())
        .then((json) => {
          setFeatures(
            json.records.map((r) => ({
              type: "Feature",
              geometry: r.fields.geo_shape,
              properties: r.fields,
            })),
          );
        });
    }
  }, [sourceUrl]);

  useEffect(() => {
    setFeatures(features);
  }, [features]);

  return <VectorLayer source={source} {...other} />;
};

JSONLayer.propTypes = {
  sourceUrl: PropTypes.string,
  features: PropTypes.arrayOf(PropTypes.shape()),
};

JSONLayer.defaultProps = {
  sourceUrl: undefined,
  features: [],
};

export default JSONLayer;
