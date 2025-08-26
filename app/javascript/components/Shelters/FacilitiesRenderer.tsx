import { CustomCellRendererProps } from "@ag-grid-community/react";
import React from "react";

const FacilitiesRenderer = (props: CustomCellRendererProps) => {
  return !props.value
    ? ""
    : props.value.map((v) => (
        <span className="react-tagsinput-tag" key={v.name}>
          {v.number} {v.name}
        </span>
      ));
};

export default FacilitiesRenderer;
