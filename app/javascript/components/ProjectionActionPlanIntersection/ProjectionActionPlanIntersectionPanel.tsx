import React, { useEffect, useState } from "react";
import { useProjectionStore } from "../../store";

import axios from "axios";
import ActionPlanShow from "../ActionPlan/ActionPlanShow";
import { ActionPlanSummary } from "../ActionPlan/ActionPlanSummary";
import { Spinner } from "react-bootstrap";

type CurrentOptionType = "forecast" | "scenario";

const ProjectionActionPlanIntersectionPanel = ({
  show,
  close,
  updateCount,
  setLoading,
}: {
  show: boolean;
  close: () => void;
  updateCount: (count: number) => void;
  setLoading: (loading: boolean) => void;
}) => {
  const [opennedPlanId, setOpennedPlanId] = useState();
  const [actionPlans, setActionPlans] = useState<object>({});
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const [currentOptions, setCurrentOptions] = useState<{
    type: CurrentOptionType;
    id: string;
  }>();

  const organisationId = localStorage.getItem("currentOrg");

  useEffect(() => {
    if (!selectedProjection) {
      setCurrentOptions(undefined);
      return;
    }
    if (selectedProjection.type === "multi-scenario") {
      setCurrentOptions({
        type: "scenario",
        id: selectedProjection.scenarios
          .map((scenario) => scenario.id.toString())
          .join("+"),
      });
    } else {
      setCurrentOptions({
        type: selectedProjection.type,
        id: selectedProjection.id.toString(),
      });
    }
  }, [selectedProjection]);

  const scenarioId = () => {
    return (
      (currentOptions?.id || "") +
      (organisationId ? `&oid=${organisationId}` : "")
    );
  };

  useEffect(() => {
    if (!scenarioId()) {
      updateCount(0);
      return;
    }
    setLoading(true);
    if (!actionPlans[scenarioId()]) {
      updateCount(0);

      actionPlans[scenarioId()] = undefined;
      setActionPlans({ ...actionPlans });
      axios
        .get(`/action_plans/by_scenario.json?scenario_id=` + scenarioId())
        .then((response) => {
          actionPlans[scenarioId()] = response.data;
          setActionPlans({ ...actionPlans });
          const count = Object.values(actionPlans[scenarioId()]).length;
          updateCount(count);
        })
        .catch((err) => {
          console.warn(err);
          actionPlans[scenarioId()] = [];
          setActionPlans({ ...actionPlans });
        });
    } else {
      const count = actionPlans[scenarioId()]
        ? Object.values(actionPlans[scenarioId()]).length
        : 0;
      updateCount(count);
    }
    setLoading(false);
  }, [currentOptions]);

  return (
    <div id="sidebar-forecast-options" className={show ? "visible" : undefined}>
      <i
        className="fas fa-times icon-btn close-btn"
        onClick={() => close()}
      ></i>
      {currentOptions ? (
        <>
          <h1>Plan d&apos;actions</h1>
          {selectedProjection?.type !== "multi-scenario" && (
            <h4>{selectedProjection?.label}</h4>
          )}
          {organisationId &&
            currentOptions.type === "scenario" &&
            actionPlans[scenarioId()] === undefined && <Spinner></Spinner>}
          {organisationId &&
            currentOptions.type === "scenario" &&
            actionPlans[scenarioId()] && (
              <>
                <h4>À activer: {actionPlans[scenarioId()].length}</h4>
                <div className="accordion sidebar-plans" id="accordion-plans">
                  {actionPlans[scenarioId()].map((actionPlan, index) => {
                    return (
                      <div key={`${actionPlan.id}-${index}`} className="card">
                        <div className="card-header text-left">
                          <h6
                            id={`heading` + actionPlan.id}
                            className="collapsed"
                            data-bs-toggle="collapse"
                            data-bs-target={`#collapse` + actionPlan.id}
                            aria-expanded="true"
                            aria-controls={`collapse` + actionPlan.id}
                            style={{ cursor: "pointer" }}
                          >
                            {actionPlan.name}
                          </h6>
                          <i
                            className="fas fa-clipboard-list hint-view"
                            onClick={() => {
                              setOpennedPlanId(actionPlan.id);
                            }}
                          ></i>
                        </div>
                        <div
                          className="collapse accordion-collapse"
                          id={`collapse` + actionPlan.id}
                          aria-labelledby={`heading` + actionPlan.id}
                          data-bs-parent="#accordion-plans"
                        >
                          <div className="card-body ">
                            <ActionPlanSummary
                              actionPlan={actionPlan}
                              withTitle={false}
                            ></ActionPlanSummary>
                          </div>
                        </div>
                      </div>
                    );
                  })}
                </div>
              </>
            )}
        </>
      ) : (
        <h1>Pas de prévisions disponible</h1>
      )}
      {opennedPlanId && (
        <ActionPlanShow
          id={opennedPlanId}
          onClose={() => setOpennedPlanId(undefined)}
        ></ActionPlanShow>
      )}
    </div>
  );
};
export default ProjectionActionPlanIntersectionPanel;
