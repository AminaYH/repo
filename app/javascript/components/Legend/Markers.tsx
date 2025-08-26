import React from "react";
import Tooltip from "../Tooltip/Tooltip";

export const Markers = ({ keyName, label, icon, isVisible, onToggle }) => {
  return (
    <Tooltip
      text={isVisible ? `Cacher ${label}` : `Afficher ${label}`}
      position="top"
    >
      <div
        className="selectable"
        style={{
          cursor: "pointer",
          opacity: isVisible ? 1 : 0.4,
          transition: "filter 0.3s, opacity 0.3s",
          filter: isVisible ? "none" : "grayscale(100%) brightness(60%)",
        }}
        onClick={() => onToggle(keyName)}
      >
        <img src={icon} alt={label} />
      </div>
    </Tooltip>
  );
};
