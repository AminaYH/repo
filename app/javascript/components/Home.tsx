import React, { useState, useEffect, useMemo, useCallback } from "react";
import {
  useMapStore,
  useSelectionStore,
  useProjectionStore,
  useHazardStore,
} from "../store";

import Map from "./Map/Map";
import { SearchBar } from "./SearchBar/SearchBar";
import StakeSelector from "./Stake/StakeSelector";
import ProjectionSelector from "./Projection/ProjectionSelector";
import Stake from "./Stake/Stake";
import ProjectionStakeIntersection from "./ProjectionStakeIntersection/ProjectionStakeIntersection";
import ProjectionActionPlanIntersection from "./ProjectionActionPlanIntersection/ProjectionActionPlanIntersection";
import Legend from "./Legend/Legend";
import ProjectionUpdateNotifier from "./Projection/ProjectionUpdateNotifier";

import {
  useHazard,
  useHazards,
  useProjections,
  useForecastFeatureResults,
  useScenarioFeatureResults,
  useLegend,
  useMapData,
  useStakeGeometry,
  useResourceData,
  useIsMobile,
} from "../hooks";

import {
  formatMapStyle,
  buildLegendTree,
  initMapLayersVisibility,
  applyLegendVisibilityOnMapLayers,
  getLegendVisibilityDictionary,
  getDefaultHazardId,
  applyLayout,
} from "../utils";

import type {
  Map as MapStyle,
  MapLayerAbstraction,
  HazardDisplayInterval,
  LegendTreeNode,
  MapMarkerType,
} from "../types";

const Home = ({ id: mapId }: { id: string }) => {
  // Hazard
  const { data: hazards } = useHazards();
  const selectedHazardId = useHazardStore((state) => state.selectedHazardId);
  const setSelectedHazardId = useHazardStore(
    (state) => state.setSelectedHazardId
  );
  const { data: hazardData } = useHazard(selectedHazardId);
  const hazard = hazardData?.hazard;
  const hazardTimeIntervals = hazardData?.timeIntervals;
  const [hazardTime, setHazardTime] = useState<number>(0); // only for hazard visualisation in forecast mode
  const [showHazardTooltip, setShowHazardTooltip] = useState<boolean>(true);

  //Legend
  const { data: rawLegend } = useLegend(mapId);
  const [legendTree, setLegendTree] = useState<LegendTreeNode[]>([]);
  const [selectedCategory, setSelectedCategory] = useState<LegendTreeNode>();
  const isMobile = useIsMobile();
  const [showLegendPanel, setShowLegendPanel] = useState<boolean>(
    () => !isMobile
  );

  //Map
  const { data: rawMapData } = useMapData(mapId, rawLegend);
  const [mapStyle, setMapStyle] = useState<MapStyle | undefined>();
  const [mapLayers, setMapLayers] = useState<MapLayerAbstraction[]>([]);
  const [isMulti, setIsMulti] = useState<boolean>(false);
  const [mapLoaded, setMapLoaded] = useState<boolean>(false);

  const mapMode = useMapStore((state) => state.mapMode);
  //ressources
  const showResourcesOnMap = rawMapData?.showResourcesOnMap;
  const organisationId = localStorage.getItem("currentOrg") || undefined;
  const { data: ressources } = useResourceData(showResourcesOnMap);

  const [mapMarkerAbstraction, setMapMarkerAbstraction] = React.useState<
    Record<MapMarkerType, boolean>
  >({
    vehicles: true,
    assets: true,
    shelters: true,
    placemark: true,
  });
  useEffect(() => {
    setMapMarkerAbstraction((prev) => ({
      ...prev,
      vehicles: true,
      assets: true,
      shelters: true,
      placemark: true,
    }));
  }, []);
  const setShowMarker = (markerType: MapMarkerType, visible: boolean) => {
    setMapMarkerAbstraction((prev) => ({
      ...prev,
      [markerType]: visible,
    }));
  };

  // Projection
  const { data: projections, isLoading: isLoadingProjections } = useProjections(
    hazardData?.hazard
  );

  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const { data: forecastFeatureResults } = useForecastFeatureResults(
    mapId,
    selectedProjection
  );

  const { data: scenarioFeatureResults } = useScenarioFeatureResults(
    mapLayers,
    selectedProjection
  );

  // Projection Stake Intersection
  const [timeIntervals, setTimeIntervals] = useState<HazardDisplayInterval[]>(
    []
  ); // for hazard and stake intersection
  const [showHazardStakeIntersection, setShowHazardStakeIntersection] =
    useState<boolean>(false);

  //Stakes
  const selectedStakes = useSelectionStore((state) => state.selectedStakes);
  const editingStakeGeometry = useSelectionStore(
    (state) => state.editingStakeGeometry
  );
  const { data: stakeGeometry } = useStakeGeometry(editingStakeGeometry);

  // Hazards
  useEffect(() => {
    if (!hazards || hazards.length === 0) {
      return;
    }
    const selectedHazardId = getDefaultHazardId(mapId, hazards);
    setSelectedHazardId(selectedHazardId);
  }, [hazards]);

  // Hazard (time intervals)
  useEffect(() => {
    if (hazardTimeIntervals) {
      // Set the time intervals for the hazard
      setTimeIntervals(hazardTimeIntervals);
    }
  }, [hazardTimeIntervals]);

  // Map Data
  useEffect(() => {
    if (!rawMapData || !rawLegend || !hazardTimeIntervals) {
      return;
    }
    const legendVisibilityDictionary = getLegendVisibilityDictionary(mapId);
    const legendTree = buildLegendTree(legendVisibilityDictionary, rawLegend);
    setLegendTree(legendTree);

    // Format Map Style
    const { mapData, mapLayersAbstraction } = formatMapStyle(
      rawMapData,
      hazardTimeIntervals
    );

    // Apply initial visibility on Map Layers Abstracted
    const mapLayersInitializedWithVisibility = initMapLayersVisibility(
      mapLayersAbstraction,
      legendTree
    );

    // Apply Layout on Map Data Layers
    applyLayout(mapData, mapLayersInitializedWithVisibility);

    // Set State
    setMapLayers(mapLayersInitializedWithVisibility);
    setMapStyle(mapData);
  }, [rawMapData, hazardTimeIntervals, rawLegend]);

  // Legend
  useEffect(() => {
    setShowLegendPanel(!isMobile);
  }, [isMobile]);

  // Handlers
  const handleLegendChange = (newLegend: LegendTreeNode[]) => {
    setLegendTree([...newLegend]);
    const newMapLayers = applyLegendVisibilityOnMapLayers(mapLayers, newLegend);
    setMapLayers(newMapLayers);
  };

  const handleTimeIntervalChange = (interval: HazardDisplayInterval) => {
    setTimeIntervals((prevTimeIntervals) =>
      prevTimeIntervals.map((timeInterval) =>
        timeInterval.id === interval.id
          ? { ...timeInterval, checked: !timeInterval.checked }
          : timeInterval
      )
    );
  };

  // to-do : move filters into the store
  const buildFilters = useCallback((legendTree: LegendTreeNode[]): number[] => {
    return legendTree.flatMap((item) => {
      if (item.id) {
        return item.visibilityState === 0 ? [item.id] : [];
      } else if (item.children) {
        return buildFilters(item.children);
      }
      return [];
    });
  }, []);

  const filters = useMemo(
    () => buildFilters(legendTree),
    [legendTree, buildFilters]
  );

  const stakeLayers = useMemo(() => {
    return mapStyle?.layers?.filter(
      (layer) => layer["layer-type"] === "stake" && !layer.id.includes("-imp-")
    );
  }, [mapStyle?.layers]);

  const hasRightSide = useMemo(() => {
    if (mapMode === "edit") {
      return false;
    }
    return isMulti || showLegendPanel || selectedStakes.length > 0;
  }, [isMulti, showLegendPanel, selectedStakes, mapMode]);

  const hasLeftSide = useMemo(() => {
    if (mapMode === "edit") {
      return false;
    }
    return showHazardStakeIntersection;
  }, [showHazardStakeIntersection, mapMode]);

  return (
    <div id="map-container" className="map-container">
      <div
        id="map-panel"
        className={`map-panel ${hasLeftSide ? "has-left-side " : ""}${
          hasRightSide ? "has-right-side" : ""
        }`}
      >
        <Map
          organisationId={organisationId}
          style={mapStyle}
          layout={mapLayers}
          forecastFeatureResults={forecastFeatureResults}
          scenarioFeatureResults={scenarioFeatureResults}
          stakeGeometry={stakeGeometry}
          hazard={hazard}
          hazardTime={hazardTime}
          timeIntervals={timeIntervals}
          showHazardTooltip={showHazardTooltip}
          setIsMulti={setIsMulti}
          mapMarkerAbstraction={mapMarkerAbstraction}
          ressources={showResourcesOnMap ? ressources : undefined}
          onLoaded={() => setMapLoaded(true)}
        />
        {mapMode === "default" && (
          <>
            <SearchBar />
            <Legend
              mapId={mapId}
              hazards={hazards}
              hazard={hazard}
              legendTree={legendTree}
              timeIntervals={timeIntervals}
              showLegendPanel={showLegendPanel}
              mapMarkerAbstraction={mapMarkerAbstraction}
              showResourcesOnMap={showResourcesOnMap}
              setShowLegendPanel={setShowLegendPanel}
              onChange={handleLegendChange}
              onChangeShowHazardTooltip={() =>
                setShowHazardTooltip(!showHazardTooltip)
              }
              onSelectedCategory={(category) => setSelectedCategory(category)}
              onChangeTimeIntervals={handleTimeIntervalChange}
              onChangeHazardTime={(time) => setHazardTime(time)}
              onChangeResourceMarkerVisibility={setShowMarker}
            />
            <StakeSelector
              selectedCategory={selectedCategory}
              setSelectedCategory={setSelectedCategory}
              isMulti={isMulti}
              setIsMulti={setIsMulti}
            />
            <Stake layers={mapLayers} />
            <ProjectionSelector
              mapId={mapId}
              hazard={hazard}
              projections={projections}
              loading={isLoadingProjections}
            />
            {mapLoaded && (
              <>
                {hazard?.hasThreats && (
                  <ProjectionStakeIntersection
                    timeIntervals={hazardTimeIntervals}
                    filters={filters}
                    stakeLayers={stakeLayers}
                    showHazardStakeIntersection={showHazardStakeIntersection}
                    setShowHazardStakeIntersection={
                      setShowHazardStakeIntersection
                    }
                  />
                )}
                <ProjectionActionPlanIntersection
                  timeIntervals={hazardTimeIntervals}
                />
              </>
            )}
            {hazard && (
              <ProjectionUpdateNotifier mapId={mapId} hazard={hazard} />
            )}
          </>
        )}
        {mapMode === "routing" && <SearchBar />}
      </div>
    </div>
  );
};

export default Home;
