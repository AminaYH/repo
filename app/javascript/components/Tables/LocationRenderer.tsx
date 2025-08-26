import { CustomCellRendererProps } from "@ag-grid-community/react";
import React from "react";

const LocationRenderer = (props: CustomCellRendererProps) => {
  return !props.value || !props.value?.label ? (
    ""
  ) : (
    <div className="search-result sm">
      <img
        src={`/layers/${props.value.layerId || props.value.layer_id}/icon.svg`}
      />
      {props.value.label}
    </div>
  );
};

export default LocationRenderer;
