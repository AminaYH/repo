import React, { useState, useMemo } from "react";
import { SideFloatingButton } from "../Button";
import ProjectionActionPlanIntersectionPanel from "./ProjectionActionPlanIntersectionPanel";

import { HazardDisplayInterval } from "../../types";

const ProjectionActionPlanIntersection = ({
  timeIntervals,
}: {
  timeIntervals: HazardDisplayInterval[] | undefined;
}) => {
  const [intersectionsCount, setIntersectionsCount] = useState(0);
  const [
    showHazardActionPlanIntersection,
    setShowHazardActionPlanIntersection,
  ] = useState(false);
  const [loading, setLoading] = useState(false);

  const showButton = useMemo(() => {
    return intersectionsCount > 0;
  }, [timeIntervals, intersectionsCount]);
  return (
    <>
      {showButton && (
        <SideFloatingButton
          icon={<i className="fas fa-list-alt"></i>}
          onClick={() => setShowHazardActionPlanIntersection(true)}
          side="left"
          type="action-plan"
          loading={loading}
          intersectionsCount={intersectionsCount}
        />
      )}
      <ProjectionActionPlanIntersectionPanel
        show={showHazardActionPlanIntersection}
        updateCount={(count) => {
          setIntersectionsCount(count);
        }}
        close={() => setShowHazardActionPlanIntersection(false)}
        setLoading={setLoading}
      />
    </>
  );
};

export default ProjectionActionPlanIntersection;
