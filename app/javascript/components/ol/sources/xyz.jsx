import React, { useEffect, useContext, useState } from "react";
import PropTypes from "prop-types";
import XYZ from "ol/source/XYZ";
import TileLayer from "../layers/tile";

const XYZLayer = ({ sourceUrl, attributions, ...other }) => {
  const [source, setSource] = useState();
  useEffect(() => {
    setSource(
      new XYZ({
        url: sourceUrl,
        attributions,
      }),
    );
  }, []);

  return <TileLayer source={source} {...other} />;
};

XYZLayer.propTypes = {
  sourceUrl: PropTypes.string.isRequired,
  attributions: PropTypes.string.isRequired,
};

export default XYZLayer;
