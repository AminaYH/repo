import React from "react";
import LegendPanel from "./LegendPanel";

import { SideFloatingButton } from "../Button";
import {
  LegendTreeNode,
  Hazard,
  HazardDisplayInterval,
  HazardItem,
  MapMarkerType,
} from "../../types";

const Legend = ({
  mapId,
  hazards,
  hazard,
  legendTree,
  timeIntervals,
  showLegendPanel,
  mapMarkerAbstraction,
  showResourcesOnMap,
  setShowLegendPanel,
  onChange,
  onChangeTimeIntervals,
  onChangeHazardTime,
  onSelectedCategory,
  onChangeShowHazardTooltip,
  onChangeResourceMarkerVisibility,
}: {
  mapId: string;
  hazards: HazardItem[] | undefined;
  hazard: Hazard | undefined;
  legendTree: LegendTreeNode[];
  timeIntervals: HazardDisplayInterval[];
  showLegendPanel: boolean;
  mapMarkerAbstraction: Record<MapMarkerType, boolean>;
  showResourcesOnMap: boolean | undefined;
  setShowLegendPanel: (show: boolean) => void;
  onChange: (newLegend: LegendTreeNode[]) => void;
  onChangeTimeIntervals: (timeIntervals: HazardDisplayInterval) => void;
  onChangeHazardTime: (time: number) => void;
  onSelectedCategory: (category: LegendTreeNode) => void;
  onChangeShowHazardTooltip: (show: boolean) => void;
  onChangeResourceMarkerVisibility: (
    markerType: MapMarkerType,
    visible: boolean
  ) => void;
}) => {
  return (
    <>
      {!showLegendPanel && (
        <SideFloatingButton
          onClick={() => setShowLegendPanel(!showLegendPanel)}
          icon={<i className="fas fa-list-ul"></i>}
          side="right"
          type="legend"
        />
      )}
      <LegendPanel
        mapId={mapId}
        hazards={hazards}
        hazard={hazard}
        legendTree={legendTree}
        show={showLegendPanel}
        timeIntervals={timeIntervals}
        mapMarkerAbstraction={mapMarkerAbstraction}
        showResourcesOnMap={showResourcesOnMap}
        onChange={onChange}
        onSelectCategory={onSelectedCategory}
        onChangeShowHazardTooltip={onChangeShowHazardTooltip}
        onChangeHazardTime={onChangeHazardTime}
        onChangeTimeIntervals={onChangeTimeIntervals}
        onClose={() => setShowLegendPanel(!showLegendPanel)}
        onChangeResourceMarkerVisibility={onChangeResourceMarkerVisibility}
      />
    </>
  );
};

export default Legend;
