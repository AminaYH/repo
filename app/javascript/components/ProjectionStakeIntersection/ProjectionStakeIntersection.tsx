import React, { useState, useMemo } from "react";
import { SideFloatingButton } from "../Button";
import ProjectionStakeIntersectionPanel from "./ProjectionStakeIntersectionPanel";

import { HazardDisplayInterval, MapLayer, MapLayerMapBox } from "../../types";

const ProjectionStakeIntersection = ({
  timeIntervals,
  filters,
  stakeLayers,
  showHazardStakeIntersection,
  setShowHazardStakeIntersection,
}: {
  timeIntervals: HazardDisplayInterval[] | undefined;
  filters: number[];
  stakeLayers: (MapLayer | MapLayerMapBox)[] | undefined;
  showHazardStakeIntersection: boolean;
  setShowHazardStakeIntersection: (show: boolean) => void;
}) => {
  const [intersectionsCount, setIntersectionsCount] = useState(0);

  const showButton = useMemo(() => {
    return timeIntervals && timeIntervals.length > 0 && intersectionsCount > 0;
  }, [timeIntervals, intersectionsCount]);
  const [loading, setLoading] = useState(false);
  return (
    <>
      {showButton && (
        <SideFloatingButton
          icon={<i className="fas fa-exclamation-triangle"></i>}
          onClick={() => setShowHazardStakeIntersection(true)}
          intersectionsCount={intersectionsCount}
          type="threat"
          side="left"
          loading={loading}
        />
      )}
      <ProjectionStakeIntersectionPanel
        show={showHazardStakeIntersection}
        filters={filters}
        updateCount={(count) => {
          setIntersectionsCount(count);
        }}
        forecastIntervals={timeIntervals}
        close={() => setShowHazardStakeIntersection(false)}
        stakeLayers={stakeLayers}
        setLoading={setLoading}
      />
    </>
  );
};

export default ProjectionStakeIntersection;
