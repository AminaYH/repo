import React, { useEffect, useState } from "react";
import { useMapStore, useSelectionStore } from "../../store";
import MapboxDraw from "@mapbox/mapbox-gl-draw";
import type { Map as MaplibreGLType } from "maplibre-gl";

import MapInfoBanner from "./MapInfoBanner";
// The drawStyles file is a copy of the mapbox-gl-draw styles file
// It solves an issue on mapbox-gl-draw styles
import drawStyles from "./mapbox-gl-draw-styles";

import { useUpdateStakeGeometry } from "../../hooks";

import type { StakeGeometry, EditedStakeGeometry } from "../../types";

type GeometryHistoryState = {
  history: GeoJSON.Geometry[];
  index: number;
};

const MapStakeGeometryEditor = ({
  mapRef,
  mapLoaded,
  isEditingRef,
  stakeGeometry,
}: {
  mapRef: React.MutableRefObject<MaplibreGLType | null>;
  mapLoaded: boolean;
  isEditingRef: React.MutableRefObject<boolean>;
  stakeGeometry: StakeGeometry | undefined;
}) => {
  const setEditingStakeGeometry = useSelectionStore(
    (state) => state.setEditingStakeGeometry
  );
  const [editedStakeGeometry, setEditedStakeGeometry] = useState<
    EditedStakeGeometry | undefined
  >();
  const mapMode = useMapStore((state) => state.mapMode);
  const setMapMode = useMapStore((state) => state.setMapMode);
  const reloadVectorTileSourceFromLayer = useMapStore(
    (state) => state.reloadVectorTileSourceFromLayer
  );

  const drawRef = React.useRef<MapboxDraw | null>(null);

  const [geometryHistory, setGeometryHistory] = useState<GeometryHistoryState>({
    history: [],
    index: -1,
  });

  const { mutate: updateStakeGeometry, isPending } = useUpdateStakeGeometry();

  useEffect(() => {
    if (!mapRef.current || !mapLoaded || !stakeGeometry) return;

    const draw = new MapboxDraw({
      displayControlsDefault: false,
      defaultMode: "simple_select",
      styles: drawStyles,
    });

    drawRef.current = draw;
    mapRef.current?.addControl(draw as unknown as maplibregl.IControl);

    const handleDrawUpdate = (e) => {
      const updatedFeature = e.features[0];
      const newGeometry = updatedFeature.geometry;

      setGeometryHistory((prev) => {
        const newHistory = [
          ...prev.history.slice(0, prev.index + 1),
          newGeometry,
        ];
        return {
          history: newHistory,
          index: newHistory.length - 1,
        };
      });
    };

    mapRef.current.on("draw.update", handleDrawUpdate);

    applyGeometry(stakeGeometry.geometry, {
      id: stakeGeometry.id,
      layerId: stakeGeometry.layerId,
    });

    // Set isEditing to true to prevent click on other stakes
    isEditingRef.current = true;

    // Initialize history with the initial geometry
    setGeometryHistory({
      history: [stakeGeometry.geometry],
      index: 0,
    });

    // Workaround to enable dragPan on the map
    // Map drag is being disabled when clicking twice on a stake
    const reenableDragPan = () => {
      if (!mapRef.current?.dragPan.isEnabled()) {
        mapRef.current?.dragPan.enable();
      }
    };
    mapRef.current.on("click", reenableDragPan);

    return () => {
      if (mapRef.current && drawRef.current) {
        mapRef.current.off("click", reenableDragPan);
        mapRef.current.off("draw.update", handleDrawUpdate);
        mapRef.current.removeControl(
          drawRef.current as unknown as maplibregl.IControl
        );
        drawRef.current = null;
      }
      isEditingRef.current = false;
      setGeometryHistory({
        history: [],
        index: -1,
      });
    };
  }, [stakeGeometry, mapLoaded]);

  useEffect(() => {
    if (!stakeGeometry) return;

    return () => {};
  }, [stakeGeometry]);

  useEffect(() => {
    const { history, index } = geometryHistory;
    if (index < 0 || index >= history.length) return;
    if (!stakeGeometry) return;
    applyGeometry(history[index], {
      id: stakeGeometry.id,
      layerId: stakeGeometry.layerId,
    });
    setEditedStakeGeometry({
      layerId: stakeGeometry.layerId,
      id: stakeGeometry.id,
      geometry: history[index],
    });
  }, [geometryHistory.index]);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      const isDelete = e.key === "Delete" || e.key === "Backspace";
      const ctrlOrCmd = e.metaKey || e.ctrlKey;
      const isUndo = ctrlOrCmd && !e.shiftKey && e.key.toLowerCase() === "z";
      const isRedo =
        ctrlOrCmd &&
        (e.key.toLowerCase() === "y" ||
          (e.key.toLowerCase() === "z" && e.shiftKey));

      if (isDelete && drawRef.current) {
        deleteVertex();
        e.preventDefault();
      } else if (isUndo) {
        undo();
        e.preventDefault();
      } else if (isRedo) {
        redo();
        e.preventDefault();
      }
    };

    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, []);

  const handleSaveStakeGeometry = async () => {
    if (!editedStakeGeometry) return;
    const { layerId, id, geometry } = editedStakeGeometry;
    updateStakeGeometry(
      { layerId, id, geometry },
      {
        onSuccess: () => {
          reset();
          reloadVectorTileSourceFromLayer(layerId);
        },
        onError: () => {
          console.log("Error saving stake geometry");
          reset();
        },
      }
    );
  };

  const reset = () => {
    setEditingStakeGeometry(undefined);
    isEditingRef.current = false;
    setTimeout(() => setMapMode("default"), 100);
  };

  const handleCancel = () => {
    reset();
  };

  const deleteVertex = () => {
    if (!drawRef.current) return;
    const selected = drawRef.current.getSelected();
    if (
      selected &&
      selected.features &&
      selected.features.length > 0 &&
      drawRef.current.getMode() === "direct_select"
    ) {
      drawRef.current.trash();
    }
  };

  const undo = () => {
    if (!drawRef.current) return;
    setGeometryHistory((prev) => {
      if (prev.index <= 0) return prev;
      const newIndex = prev.index - 1;
      return { ...prev, index: newIndex };
    });
  };

  const redo = () => {
    if (!drawRef.current) return;
    setGeometryHistory((prev) => {
      if (prev.index >= prev.history.length - 1) return prev;
      const newIndex = prev.index + 1;
      return { ...prev, index: newIndex };
    });
  };

  const applyGeometry = (
    geometry: GeoJSON.Geometry,
    { id, layerId }: { id: number | undefined; layerId: number | undefined }
  ) => {
    if (!drawRef.current || !id || !layerId) return;

    drawRef.current.deleteAll();
    drawRef.current.add({
      id: id,
      type: "Feature",
      geometry,
      properties: {
        id: id,
        layerId: layerId,
      },
    });
    drawRef.current.changeMode("direct_select" as string, {
      featureId: id,
    });
  };

  if (mapMode === "edit") {
    return (
      <MapInfoBanner
        text="Editer la géométrie de l'enjeu sur la carte"
        handleCancel={handleCancel}
        handleValidate={handleSaveStakeGeometry}
        isPending={isPending}
      />
    );
  }
};

export default MapStakeGeometryEditor;
