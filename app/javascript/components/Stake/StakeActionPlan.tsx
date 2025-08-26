import React, { useEffect, useState } from "react";
import ActionPlan from "../ActionPlan";
import { ActionPlanModel } from "../ActionPlan/models";
import axios from "axios";
import { Toast } from "../Toast";
import { useProjectionStore } from "../../store";

const StakeActionPlan = ({ featureConfig, editingStakes, onUpdateConfig }) => {
  const [addingPlan, setAddingPlan] = useState<boolean>(false);
  const [actionPlansTemplates, setActionPlanTemplates] = useState<
    ActionPlanModel[]
  >([]);
  const [editedPlan, setEditedPlan] = useState<ActionPlanModel>();
  const [extendedPlanId, setExtendedPlanId] = useState<number | undefined>();
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );

  useEffect(() => {
    if (editingStakes.length === 0) {
      setAddingPlan(false);
      setEditedPlan(undefined);
    }
  }, [editingStakes]);

  const addPlan = () => {
    setAddingPlan(true);
    axios
      .get("/action_plans/templates.json")
      .then(({ data }) => setActionPlanTemplates(data));
  };

  const openPlan = (id) => {
    setExtendedPlanId(undefined);
    setEditedPlan(undefined);
    axios.get(`/action_plans/${id}.json`).then(({ data }) => {
      const existing = featureConfig.action_plans.find((a) => a.id === id);
      if (existing?.assigned_to !== editingStakes.count) {
        setExtendedPlanId(id);
        data.derived_from_id = id;
        data.id = undefined;
        for (let act of data.actions) act.id = -act.id;
      } else setExtendedPlanId(undefined);
      setEditedPlan(data);
    });
  };

  const addTemplatedPlan = (index) => {
    const plan = { ...actionPlansTemplates[index] };
    plan.organisationId = parseInt(localStorage.getItem("currentOrg") || "");
    if (plan.name.startsWith("+")) plan.name = "";
    for (const actionIndex in plan.actions) {
      plan.actions[actionIndex].index = parseInt(actionIndex);
      plan.actions[actionIndex].id = -(parseInt(actionIndex) + 1);
      plan.actions[actionIndex].crisisCells = [];
    }
    if (selectedProjection?.type == "scenario")
      plan.triggers = [
        { id: selectedProjection.id, name: selectedProjection.name },
      ];
    setEditedPlan(plan);
    setExtendedPlanId(undefined);
  };

  const assignPlan = (newPlan) => {
    let url = `/features/action_plans/update_bulk.json`;
    newPlan.assigned_to = editingStakes.length;
    setAddingPlan(false);
    setEditedPlan(undefined);
    const existing_id = featureConfig.action_plans.findIndex(
      (a) => a.id === newPlan.id
    );
    if (existing_id >= 0) featureConfig.action_plans[existing_id] = newPlan;
    else {
      if (extendedPlanId) {
        const extendedIndex = featureConfig.action_plans.findIndex(
          (a) => a.id === extendedPlanId
        );
        featureConfig.action_plans.splice(extendedIndex, 1, newPlan);
        setExtendedPlanId(undefined);
      } else {
        featureConfig.action_plans.push(newPlan);
      }
      const params = {};
      params["ids"] = editingStakes;
      params["action_plans"] = featureConfig.action_plans.map((a) => a.id);

      axios
        .post(url, params)
        .then(() => {
          onUpdateConfig({ ...featureConfig });
        })
        .catch((err) => Toast.error({ title: <p>Erreur</p>, text: err.data }));
    }
  };

  return (
    <>
      <div className="action-plans">
        {featureConfig.action_plans.map((action_plan) =>
          action_plan.assigned_to < editingStakes.length ? (
            <span
              className="action-plan-pill disabled"
              title={`Ce plan d'action ne concerne ${
                action_plan.assigned_to > 1
                  ? "que " + action_plan.assigned_to + " infrastructures"
                  : "qu'une infrastructure"
              } parmi toutes celles selectionnées`}
            >
              {action_plan.name}
            </span>
          ) : (
            <span
              className="action-plan-pill"
              onClick={() => openPlan(action_plan.id)}
            >
              {action_plan.name}
            </span>
          )
        )}
        <div className="action-plan-new">
          <a onClick={() => addPlan()}>+ Ajouter un plan d'action</a>
        </div>
        {addingPlan && (
          <div className="action-plan-templates form-group row">
            <label className="col-form-label col-sm-6">
              Choisir un modèle de plan d'action
            </label>
            <div className="col-md-6">
              <select
                className="form-control"
                onChange={(e) => addTemplatedPlan(e.target.value)}
              >
                <option>Sélectionner un modèle</option>
                {actionPlansTemplates.map((action_plan, index) => (
                  <option key={index} value={index}>
                    {action_plan.name}
                  </option>
                ))}
              </select>
            </div>
          </div>
        )}
      </div>
      {editedPlan && <ActionPlan plan={editedPlan} onCreate={assignPlan} />}
    </>
  );
};
export default StakeActionPlan;
