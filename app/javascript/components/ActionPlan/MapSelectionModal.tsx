import React, { useEffect, useState } from "react";
import {
  useSelectionStore,
  useHazardStore,
  useProjectionStore,
} from "../../store";

import Map from "../Map/Map";
import { SearchBar } from "../SearchBar/SearchBar";
import StakeSelector from "../Stake/StakeSelector";
import Stake from "../Stake/Stake";
import MapInfoBanner from "../Map/MapInfoBanner";
import Legend from "../Legend/Legend";
import { useMapData, useLegend, useHazards, useHazard } from "../../hooks";
import type {
  Map as MapStyle,
  MapLayerAbstraction,
  LegendTreeNode,
} from "../../types";

import {
  applyLayout,
  formatMapStyle,
  buildLegendTree,
  initMapLayersVisibility,
  applyLegendVisibilityOnMapLayers,
  getLegendVisibilityDictionary,
} from "../../utils";
import { SimpleModal } from "../Modal/";

const MapSelectionModal = ({
  mapId,
  onClose,
  onValidate,
}: {
  mapId: string;
  onClose: () => void;
  onValidate: () => void;
}) => {
  // Hazard
  const { data: hazards } = useHazards();
  const selectedHazardId = useHazardStore((state) => state.selectedHazardId);
  const { data: hazardData } = useHazard(selectedHazardId);
  const hazard = hazardData?.hazard;

  // Map
  const { data: rawMapData } = useMapData(mapId, []);
  const [mapStyle, setMapStyle] = useState<MapStyle | undefined>();
  const [mapLayers, setMapLayers] = useState<MapLayerAbstraction[]>([]);
  const [isMulti, setIsMulti] = useState<boolean>(false);

  //Legend
  const { data: rawLegend } = useLegend(mapId);
  const [legendTree, setLegendTree] = useState<LegendTreeNode[]>([]);
  const [selectedCategory, setSelectedCategory] = useState<LegendTreeNode>();
  const [showLegendPanel, setShowLegendPanel] = useState<boolean>(true);

  // Projection
  const setSelectedProjection = useProjectionStore(
    (state) => state.setSelectedProjection
  );

  // Selection
  const selectedStakesFiltered = useSelectionStore(
    (state) => state.selectedStakesFiltered
  );

  useEffect(() => {
    if (!rawMapData || !rawLegend) {
      return;
    }
    // Legend
    const legendVisibilityDictionary = getLegendVisibilityDictionary(mapId);
    const legendTree = buildLegendTree(legendVisibilityDictionary, rawLegend);
    setLegendTree(legendTree);

    // Format Map Style
    const { mapData, mapLayersAbstraction } = formatMapStyle(rawMapData, []);

    // Apply initial visibility on Map Layers Abstracted
    const mapLayersInitializedWithVisibility = initMapLayersVisibility(
      mapLayersAbstraction,
      legendTree
    );

    // Apply Layout on Map Data Layers
    applyLayout(mapData, mapLayersInitializedWithVisibility);

    setMapLayers(mapLayersInitializedWithVisibility);
    setMapStyle(mapData);
    setSelectedProjection(undefined);
  }, [rawMapData, rawLegend]);

  const handleLegendChange = (newLegend: LegendTreeNode[]) => {
    setLegendTree([...newLegend]);
    const newMapLayers = applyLegendVisibilityOnMapLayers(mapLayers, newLegend);
    setMapLayers(newMapLayers);
  };

  return (
    <SimpleModal
      title={`Selection (${selectedStakesFiltered.length} enjeux sélectionnés)`}
      onClose={onClose}
      onValidate={onValidate}
    >
      <div style={{ width: "90vw", height: "70vh" }}>
        <div className="map-panel">
          <SearchBar />
          <Map style={mapStyle} layout={mapLayers} setIsMulti={setIsMulti} />
          <MapInfoBanner
            text={"Selectionner les enjeux à affecter au plan d'action."}
          />
          <Legend
            mapId={mapId}
            hazards={hazards}
            hazard={hazard}
            legendTree={legendTree}
            timeIntervals={[]}
            showLegendPanel={showLegendPanel}
            setShowLegendPanel={setShowLegendPanel}
            onChange={handleLegendChange}
            onChangeShowHazardTooltip={() => {}}
            onSelectedCategory={(category) => setSelectedCategory(category)}
            onChangeTimeIntervals={() => {}}
            onChangeHazardTime={() => {}}
          />
          <StakeSelector
            selectedCategory={selectedCategory}
            setSelectedCategory={setSelectedCategory}
            isMulti={isMulti}
            setIsMulti={setIsMulti}
          />
          <Stake layers={mapLayers} />
        </div>
      </div>
    </SimpleModal>
  );
};

export default MapSelectionModal;
