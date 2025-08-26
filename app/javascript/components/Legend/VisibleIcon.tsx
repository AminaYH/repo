import React from "react";

import type { VisibilityState } from "../../types";

const VISIBLE_LAYER_ICON_COLOR = "#111111";
const HIDDEN_LAYER_ICON_COLOR = "#999999";
const LAYER_ICON_SIZE = "15px";

export const VisibleIcon = ({
  visibilityState,
  onClick,
}: {
  visibilityState: VisibilityState;
  onClick: () => void;
}) => {
  switch (visibilityState) {
    case 0:
      return (
        <i
          className="visible-icon fas fa-eye-slash"
          onClick={onClick}
          style={{
            marginRight: "0.5em",
            color: HIDDEN_LAYER_ICON_COLOR,
            fontSize: LAYER_ICON_SIZE,
          }}
        ></i>
      );
    case 1:
      return (
        <i
          className="visible-icon fas fa-eye"
          onClick={onClick}
          style={{
            marginRight: "0.5em",
            color: VISIBLE_LAYER_ICON_COLOR,
            fontSize: LAYER_ICON_SIZE,
          }}
        ></i>
      );
    case 2:
      return (
        <i
          className="visible-icon fas fa-eye"
          onClick={onClick}
          style={{
            marginRight: "0.5em",
            color: HIDDEN_LAYER_ICON_COLOR,
            fontSize: LAYER_ICON_SIZE,
          }}
        ></i>
      );
    default:
      return (
        <i
          className="visible-icon fas fa-eye"
          onClick={onClick}
          style={{
            marginRight: "0.5em",
            color: VISIBLE_LAYER_ICON_COLOR,
            fontSize: LAYER_ICON_SIZE,
          }}
        ></i>
      );
  }
};
