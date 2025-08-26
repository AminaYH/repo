import React, { useState } from "react";
import { useSelectionStore } from "../../store";
import { VisibleIcon } from "./VisibleIcon";

import type { LegendTreeNode } from "../../types";

export const LegendEntry = ({
  layer,
  onChange,
  onSelect,
}: {
  layer: LegendTreeNode;
  onChange?: (layer: LegendTreeNode) => void;
  onSelect: (layer: LegendTreeNode) => void;
}) => {
  const [expanded, setExpanded] = useState(layer.visibilityState === 2);
  const setHoveredStakes = useSelectionStore((state) => state.setHoveredStakes);

  const toggleVisibility = () => {
    layer.visibilityState =
      layer.visibilityState === 0 || layer.visibilityState === 2 ? 1 : 0;
    if (onChange !== undefined) onChange(layer);
  };

  return (
    <div
      className={`legend-row ${layer.parent ? "is-child" : ""} ${
        layer.children?.length ? "has-children" : ""
      }`}
    >
      <span
        className={`legend-entry${
          layer.id || layer.filter ? " selectable" : ""
        }`}
        onMouseEnter={() => setHoveredStakes(layer.hoverFilters)}
        onMouseLeave={() => {
          setHoveredStakes([]);
        }}
      >
        <VisibleIcon
          visibilityState={layer.visibilityState}
          onClick={() => toggleVisibility()}
        ></VisibleIcon>
        <span
          onClick={() => {
            if (layer.isSelectable) {
              onSelect(layer);
            }
            setExpanded(!expanded);
          }}
        >
          {layer.name}
        </span>
        {layer?.children && layer?.children?.length > 0 && (
          <span className="caret" onClick={() => setExpanded(!expanded)}>
            {expanded ? (
              <i className="fas fa-caret-up"></i>
            ) : (
              <i className="fas fa-caret-down"></i>
            )}
          </span>
        )}
      </span>
      {expanded &&
        layer?.children?.map((child) => {
          return (
            <LegendEntry
              key={child.uniqueKey}
              layer={child}
              onChange={onChange}
              onSelect={onSelect}
            ></LegendEntry>
          );
        })}
    </div>
  );
};
