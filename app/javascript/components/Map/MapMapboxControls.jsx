import React from "react";
import PropTypes from "prop-types";
import Infotip from "../Infotip";

class MapMapboxControls extends React.Component {
  constructor(props) {
    super(props);

    this.state = {
      debugLines: false,
    };
  }

  handleDebugLinesToggle = () => {
    const { map } = this.props,
      { debugLines } = this.state;

    if (debugLines) {
      this.setState({ debugLines: false });
      map.showTileBoundaries = false;
    } else {
      this.setState({ debugLines: true });
      map.showTileBoundaries = true;
    }
  };

  render() {
    const { handleLocationToggle } = this.props;

    return (
      <React.Fragment>
        <div
          onClick={handleLocationToggle}
          className="mapboxgl-ctrl mapboxgl-ctrl-group infotip-trigger map-control"
        >
          <button>
            <i className="fas fa-crosshairs"></i>
          </button>
          <Infotip direction={"x"} message={"jump to location"} />
        </div>
      </React.Fragment>
    );
  }
}

MapMapboxControls.propTypes = {
  handleLocationToggle: PropTypes.func,
  map: PropTypes.object,
};

export default MapMapboxControls;
