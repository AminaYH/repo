import React, { useEffect, useState } from "react";
import OSM, { ATTRIBUTION } from "ol/source/OSM";
import PropTypes from "prop-types";
import TileLayer from "../layers/tile";

const OSMLayer = ({ sourceUrl, ...other }) => {
  const [source, setSource] = useState();
  useEffect(() => {
    setSource(
      new OSM({
        url: sourceUrl,
        attributions: ATTRIBUTION,
      }),
    );
  }, []);

  return <TileLayer source={source} {...other} />;
};

OSMLayer.propTypes = {
  sourceUrl: PropTypes.string,
};

OSMLayer.defaultProps = {
  sourceUrl: undefined,
};

export default OSMLayer;
