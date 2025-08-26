import axios from "axios";
import React, { useEffect, useRef, useState } from "react";
import ActionPlanShow from "./ActionPlanShow";
import { OverlayTrigger, Tooltip } from "react-bootstrap";
import { ActionPlanSummary } from "./ActionPlanSummary";

const ActionPlansCompare = ({ show, onClose, feature, impactHour }) => {
  const [actionPlans, setActionPlans] = useState([]);
  const [scrollIndex, setScrollIndex] = useState(0);
  const [opennedPlanId, setOpennedPlanId] = useState();
  const actionScroller = useRef();

  const actionPlanTime = (actionPlan, limitHour) => {
    const implementationHours =
      Math.ceil(actionPlan.implementationTime_sec / 3600) || 0;
    const validityHours =
      Math.floor(actionPlan.validityTime_sec / 3600) || 99999;
    let implementationLimit =
      limitHour !== undefined ? limitHour - implementationHours : 0;
    if (implementationLimit < 0) implementationLimit = 0;
    const validityStart =
      limitHour !== undefined
        ? implementationLimit + implementationHours
        : implementationHours;
    const validityLimit = validityStart + validityHours;
    return [implementationLimit, validityStart, validityLimit];
  };

  const planHourlyClassName = (hour, actionPlanTimes, isTooLate) => {
    const h = hour;
    let mClass = //actionPlanTimes[0]<0? 'e' :
      h < actionPlanTimes[0]
        ? "p"
        : h < actionPlanTimes[1]
        ? isTooLate
          ? "il"
          : "i"
        : h < actionPlanTimes[2]
        ? "v"
        : "e";
    if (impactHour && (h === actionPlanTimes[0] || h === actionPlanTimes[2]))
      mClass += " markpoint";
    if (h === impactHour) mClass += " impacttime";
    if (h % 24 === 0) mClass += " tick";
    return mClass;
  };

  const openShowPlan = (id) => {
    setOpennedPlanId(id);
  };

  useEffect(() => {
    if (feature) {
      const lid = feature.layerId.split("-").reverse()[0];
      axios
        .get(`/layers/${lid}/features/${feature.id}/action_plans.json`)
        .then(({ data }) => setActionPlans(data))
        .catch(() => {
          console.warn("Error in loading feature configuration");
        });
    }
  }, [feature]);

  useEffect(() => {
    actionScroller.current.scrollTo({
      left: 320 * scrollIndex,
      behavior: "smooth",
    });
  }, [scrollIndex]);

  const hourlyCell = (i, actionPlanTimes) => {
    const className =
      planHourlyClassName(i, actionPlanTimes, actionPlanTimes[1] > impactHour) +
      (i === 0 ? " tick" : "");
    const title = className.startsWith("i markpoint")
      ? "Heure de déclenchement limite"
      : className.startsWith("e markpoint")
      ? "Fin de validité"
      : className.startsWith("il")
      ? "Implémentation (dégradée)"
      : className.startsWith("i")
      ? "Implémentation"
      : className.startsWith("v")
      ? "Plan valide"
      : className.startsWith("e")
      ? "Obsolète"
      : "Temps pour agir";
    return (
      <OverlayTrigger overlay={<Tooltip>{title}</Tooltip>}>
        <td className={className} key={i}></td>
      </OverlayTrigger>
    );
  };

  return (
    <div className={"action-plans-compare " + (show ? "visible" : "")}>
      <i
        className="fas fa-times icon-btn close-btn"
        onClick={() => {
          show = false;
          if (onClose) onClose();
        }}
      ></i>
      <h1>
        Visualisation des plans d'actions
        {actionPlans && actionPlans.length > 0 && (
          <>
            &nbsp;
            <i
              className="fas fa-arrow-left btn-scroll"
              onClick={() => setScrollIndex(Math.max(scrollIndex - 1, 0))}
            ></i>
            &nbsp;
            <i
              className="fas fa-arrow-right btn-scroll"
              onClick={() =>
                setScrollIndex(
                  Math.min(
                    scrollIndex + 1,
                    Math.ceil(
                      (actionScroller.current.scrollWidth -
                        actionScroller.current.clientWidth) /
                        320
                    )
                  )
                )
              }
            ></i>
          </>
        )}
      </h1>
      <div
        className="action-plans"
        ref={actionScroller}
        style={{
          height:
            "calc(100vh - " +
            (36 * actionPlans?.length + 140).toString() +
            "px)",
        }}
      >
        {actionPlans?.length == 0 && (
          <div
            style={{
              margin: "100px auto",
              textAlign: "center",
              fontStyle: "italic",
            }}
          >
            <h2>Pas de plan d'action configuré pour {feature.label}</h2>
          </div>
        )}
        {actionPlans &&
          actionPlans.map((actionPlan) => (
            <ActionPlanSummary
              actionPlan={actionPlan}
              openPlan={openShowPlan}
            ></ActionPlanSummary>
          ))}
      </div>
      {actionPlans?.length > 0 && (
        <div className="timeline">
          <table className="timeline-table">
            <tbody>
              <tr className="header-row">
                <td className="header-column">
                  <h3>
                    <i className="fas fa-clock"></i>
                  </h3>
                </td>
                <td className={"tick"}>
                  <h3>T0</h3>
                </td>
                {[...Array(23).keys()].map((i) =>
                  i + 1 === impactHour ? (
                    <td className={"impacttime"}>
                      <h3>T+{impactHour}: Impact</h3>
                    </td>
                  ) : (
                    <td></td>
                  )
                )}
                <td className={"tick"}>
                  <h3>T+24h</h3>
                </td>
                {[...Array(23).keys()].map((i) =>
                  i + 1 + 24 === impactHour ? (
                    <td className={"impacttime"}>
                      <h3>T+{impactHour}: Impact</h3>
                    </td>
                  ) : (
                    <td></td>
                  )
                )}

                <td className={"tick"}>
                  <h3>T+48h</h3>
                </td>
                {[...Array(23).keys()].map((i) =>
                  i + 1 + 48 === impactHour ? (
                    <td className={"impacttime"}>
                      <h3>T+{impactHour}: Impact</h3>
                    </td>
                  ) : (
                    <td></td>
                  )
                )}
                <td className={"tick"}>
                  <h3>T+72h</h3>
                </td>
              </tr>
              {actionPlans.map((actionPlan) => {
                const actionPlanTimes = actionPlanTime(actionPlan, impactHour);
                return (
                  <React.Fragment key={actionPlan.id}>
                    <tr>
                      <td className="header-column">
                        <OverlayTrigger
                          placement="right"
                          overlay={<Tooltip>{actionPlan.name}</Tooltip>}
                        >
                          <h3>{actionPlan.name}</h3>
                        </OverlayTrigger>
                      </td>
                      {[...Array(24).keys()].map((i) =>
                        hourlyCell(i, actionPlanTimes)
                      )}
                      {[...Array(24).keys()].map((i) =>
                        hourlyCell(i + 24, actionPlanTimes)
                      )}
                      {[...Array(24).keys()].map((i) =>
                        hourlyCell(i + 48, actionPlanTimes)
                      )}
                      <td className="tick"></td>
                    </tr>
                    <tr className="empty-row">
                      {[...Array(72).keys()].map((i) => (
                        <td
                          className={`${
                            i - 1 === impactHour ? "impacttime" : ""
                          }`}
                        ></td>
                      ))}
                    </tr>
                  </React.Fragment>
                );
              })}
            </tbody>
          </table>
        </div>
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
export default ActionPlansCompare;
