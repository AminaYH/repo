import React, { useEffect, useState, useRef } from "react";
import axios from "axios";
import { Field, FieldArray, Form, Formik, FormikProps } from "formik";
import DraggableList from "react-draggable-list";

import { useMapStore, useSelectionStore } from "../../store";

import { FieldWithError } from "../Form/Error";
import { Toast } from "../Toast";
import { parseInterval } from "../IntervalUtil";
import Select from "react-select";
import { SearchBar } from "../SearchBar/SearchBar";
import { Button } from "react-bootstrap";
import KeyrosModal from "../Modal";
import {
  ActionModel,
  ActionPlanModel,
  ActionPlanParams,
  ActionTemplate,
  SimpleLayer,
} from "./models";
import ActionItem from "./Action";
import MapSelectionModal from "./MapSelectionModal";
import CreateScenarioModal from "./CreateScenarioModal";

import type { Station, ScenarioDataForCreation } from "../../types";
import { TooltipIconButton } from "../Button";
import RichTextInput from "../Input/RichTextInput";

const ActionPlan = ({
  id,
  plan,
  onCreate,
  showStakes = false,
  clone = false,
}: ActionPlanParams) => {
  const selectedStakes = useSelectionStore((state) => state.selectedStakes);
  const setSelectedStakes = useSelectionStore(
    (state) => state.setSelectedStakes
  );
  const setSelectedStakesFiltered = useSelectionStore(
    (state) => state.setSelectedStakesFiltered
  );
  const setMapMode = useMapStore((state) => state.setMapMode);

  const csrfToken = document.querySelector<any>("[name=csrf-token]").content;
  axios.defaults.headers.common["X-CSRF-TOKEN"] = csrfToken;
  axios.defaults.headers.common["Key-Inflection"] = "camel";

  const queryParams = new URLSearchParams(location.search);
  const organisationId =
    parseInt(queryParams.get("oid") || "") ||
    (localStorage.getItem("currentOrg")
      ? parseInt(localStorage.getItem("currentOrg") || "")
      : undefined);

  const mapId = queryParams.get("map"); // id of the

  const emptyActionPlan = (): ActionPlanModel => ({
    id: undefined,
    derived_from_id: undefined,
    name: "",
    comment: "",
    cost: undefined,
    costUnit: "€",
    hazardLimitation: undefined,
    reputationImpact: undefined,
    actions: [],
    assigned_to: undefined,
    implementationTime: undefined,
    validityTime: undefined,
    stakesRelation: "",
    impactedFeatures: [],
    triggers: [],
    validityTriggers: [],
    organisationId,
  });

  const formikRef = useRef<FormikProps<ActionPlanModel> | null>(null);
  const [openSelectionPopup, setOpenSelectionPopup] = useState(false);
  const [openAddNewScenarioPopup, setOpenAddNewScenarioPopup] = useState(false);
  const [stations, setStations] = useState<Station[]>([]);
  const [hazards, setHazards] = useState<Hazard[]>([]);

  const [actionPlan, setActionPlan] = useState<ActionPlanModel>(
    plan || JSON.parse(localStorage.getItem("draftPlan")) || emptyActionPlan
  );
  const [actionTemplates, setActionTemplates] = useState<
    ActionTemplate | undefined
  >();
  const [crisisCells, setCrisisCells] = useState([]);
  const [scenarios, setScenarios] = useState<SimpleLayer[]>();

  const [showTemplates, setShowTemplates] = useState(false);
  const [actionPlansTemplates, setActionPlanTemplates] = useState<
    ActionPlanModel[]
  >([]);
  const [formTouched, setFormTouched] = useState(false);
  const [expandFeatures, setExpandFeatures] = useState(false);
  const [showConfirmationModal, setShowConfirmationModal] = useState(false);
  const [hasCloned, setHasCloned] = useState(false);

  localStorage.removeItem("draftPlan");

  const setActionIndex = (actionPlan) => {
    actionPlan.actions.forEach((a, i) => (a.index = i));
  };

  useEffect(() => {
    if (showTemplates && !actionPlansTemplates.length)
      axios
        .get("/action_plans/templates.json")
        .then(({ data }) => setActionPlanTemplates(data));
  }, [showTemplates]);

  const addTemplatedPlan = (index) => {
    const plan = { ...actionPlansTemplates[index] };
    plan.organisationId = parseInt(localStorage.getItem("currentOrg") || "");
    if (plan.name.startsWith("+")) plan.name = "";
    for (const actionIndex in plan.actions) {
      plan.actions[actionIndex].index = parseInt(actionIndex);
      plan.actions[actionIndex].id = -(parseInt(actionIndex) + 1);
      plan.actions[actionIndex].crisisCells = [];
      if (
        plan.actions[actionIndex].type &&
        !plan.actions[actionIndex].specifications
      ) {
        plan.actions[actionIndex].specifications = {};
        for (const field of actionTemplates.templates[
          plan.actions[actionIndex].type
        ].fields)
          plan.actions[actionIndex].specifications[field] = undefined;
      }
    }
    setActionPlan(plan);
    setShowTemplates(false);
  };

  useEffect(() => {
    if (!id) return;
    axios
      .get<ActionPlanModel>(
        `/action_plans/${id}.json${showStakes ? "?features=1" : ""}`
      )
      .then((response) => {
        const plan = response.data;
        setActionIndex(plan);
        if (clone) {
          plan.id = undefined;
          plan.name = "Clone de " + (plan.name || "");
          for (let act of plan.actions) act.id = -(act?.id || 0);
          setHasCloned(true);
        }
        setActionPlan(plan);
      });
  }, [id]);

  useEffect(() => {
    if (!actionPlan) return;
    let url = "";
    if (actionPlan.organisationId)
      url = `/layers/scenarios.json?oid=${actionPlan.organisationId}`;
    else if (actionPlan.triggers.length)
      url = `/layers/scenarios.json?lid=${actionPlan.triggers[0].id}`;
    else return;
    axios.get<SimpleLayer[]>(url).then(({ data }) => {
      setScenarios(data);
    });
  }, [actionPlan]);

  useEffect(() => {
    if (!actionPlan) return;
    axios
      .get(
        `/crisis_cells.json${
          actionPlan.organisationId ? "?oid=" + actionPlan.organisationId : ""
        }`
      )
      .then(({ data }) => {
        setCrisisCells(data);
      });
  }, [actionPlan]);

  useEffect(() => {
    if (!actionPlan?.organisationId) return;
    if (queryParams.has("map"))
      axios
        .get(`/maps/${queryParams.get("map")}/organisation.json`)
        .then(({ data }) => {
          if (actionPlan.organisationId !== data) {
            Toast.error({
              title: "Erreur de requête",
              text: "Paramètres invalides, veuillez réessayer",
            });
            setTimeout(
              () =>
                (location.href =
                  "/action_plans" +
                  (actionPlan.organisationId
                    ? "?oid=" + actionPlan.organisationId
                    : "")),
              500
            );
          }
        });
  }, []);

  useEffect(() => {
    axios
      .get<ActionTemplate>(`/action_plans/action_templates.json`)
      .then(({ data }) => {
        setActionTemplates(data);
        if (plan)
          for (const action of plan.actions)
            if (action.type && !action.specifications) {
              action.specifications = {};
              for (const field of data.templates[action.type].fields)
                action.specifications[field] = undefined;
            }
      });
  }, []);

  const save = async (values) => {
    const params = { ...values };
    params.actions_attributes = params.actions.map((a, idx) => {
      if (a.specifications.contact?.id)
        a.specifications.contact = a.specifications.contact.id;
      return {
        id: a.id > 0 ? a.id : null,
        title: a.title,
        position: idx,
        action_type: a.type,
        specifications: { ...a.specifications },
        crisis_cells: a.crisisCells,
      };
    });
    delete params["actions"];
    params.impacted_features_attributes = params.impactedFeatures;
    delete params["impactedFeatures"];

    if (params["triggers"])
      params.trigger_ids = params["triggers"].map((t) => t.id);
    params["implementationTime"] = parseInterval(params["implementationTime"]);
    params["validityTime"] = parseInterval(params["validityTime"]);
    if (params["validityTriggers"]) {
      params.validity_trigger_ids = params["validityTriggers"].map((t) => t.id);
    }
    let url = "/action_plans.json";
    let method = axios.post;
    if (values.id) {
      for (let action of actionPlan.actions)
        if (
          !params.actions_attributes.some(
            (a) => (action.id || 999999) < 0 || a.id === action.id
          )
        )
          params.actions_attributes.push({ id: action.id, _destroy: true });
      url = "/action_plans/" + id + ".json";
      method = axios.put;
    }
    for (let action of params.actions_attributes)
      for (let key in action.specifications)
        if (action.specifications[key] === undefined)
          action.specifications[key] = null;

    return method(url, params)
      .then(({ data }) => {
        Toast.success({ title: <p>Plan d'action enregistré</p> });
        if (onCreate) onCreate(data);
        else
          setTimeout(
            () =>
              (location.href =
                "/action_plans" +
                (actionPlan.organisationId
                  ? "?oid=" + actionPlan.organisationId
                  : "")),
            500
          );
      })
      .catch((err) => Toast.error({ title: <p>Erreur</p>, text: err.data }));
  };

  const selectStake = (push, list, selected: any) => {
    if (!list.find((f) => f.label === selected.label))
      if (selected.featureType)
        push({
          prio: 2,
          label: selected.label,
          featureId: selected.id,
          featureType: selected.featureType,
        });
      else
        push({
          prio: selected.value === "all" ? 0 : 1,
          label: selected.text,
          featureId: selected.value != "all" ? selected.value : undefined,
          featureType:
            selected.value === "all"
              ? "all"
              : selected.value.indexOf("-sub-") >= 0
              ? "subLayer"
              : "layer",
        });
  };

  const openMapSelection = () => {
    setOpenSelectionPopup(!openSelectionPopup);
    setMapMode("selection");
  };

  const onValidateSelection = () => {
    setOpenSelectionPopup(false);

    const selected = selectedStakes.map((stake) => {
      return {
        prio: 2,
        label: stake.label,
        featureId: stake.id,
        layerId: stake.layerId,
      };
    });

    const currentImpactedFeatures =
      (formikRef.current?.getFieldMeta?.("impactedFeatures")?.value as any[]) ||
      [];

    const newImpactedFeatures = [...currentImpactedFeatures, ...selected];
    formikRef.current?.setFieldValue?.("impactedFeatures", newImpactedFeatures);

    setMapMode("default");
  };

  const onCancelSelection = () => {
    setOpenSelectionPopup(false);
    setSelectedStakes([]);
    setSelectedStakesFiltered([]);
    setMapMode("default");
  };

  useEffect(() => {
    if (!organisationId) return;
    const fetchStations = async () => {
      const response = await fetch(
        `/features/references.json?oid=${organisationId}`
      );
      const stations = await response.json();
      setStations(stations);
    };
    fetchStations();
  }, []);

  useEffect(() => {
    if (!organisationId) return;
    const fetchHazards = async () => {
      const response = await fetch(
        `/forecastable_models.json?oid=${organisationId}`
      );
      const hazards = await response.json();
      setHazards(hazards);
    };
    fetchHazards();
  }, []);

  const onValidateCreateScenario = async (
    newScenario: ScenarioDataForCreation
  ) => {
    try {
      const response = await axios.post(
        `/layers/scenarios.json?oid=${organisationId}`,
        newScenario
      );

      const newScenarioCreated = response.data;
      const newScenarios = [...scenarios, newScenarioCreated];
      setScenarios(newScenarios);

      const currentTriggers =
        (formikRef.current?.getFieldMeta?.("triggers")?.value as any[]) || [];
      const newTriggers = [
        ...currentTriggers,
        { id: newScenarioCreated.id, name: newScenarioCreated.name },
      ];
      formikRef.current?.setFieldValue?.("triggers", newTriggers);
      Toast.success({ title: "Scénario créé avec succès" });
      setOpenAddNewScenarioPopup(false);
    } catch ({ response: { data } }) {
      console.error("Error creating scenario:", data);
      Toast.error({
        title: "Erreur lors de la création du scénario",
        errors: data,
      });
    }
  };

  return (
    <>
      {actionTemplates && (!id || actionPlan.id || (clone && hasCloned)) && (
        <div className="configuration action-plan">
          <div className="action-plan-header">
            {actionPlan?.id || !showStakes ? (
              <h2 className="mb-2">Caractéristiques générales du plan</h2>
            ) : (
              <>
                <h2 className="mb-2">Nouveau plan d'action</h2>
                {showTemplates ? (
                  <div className="shift-top-6 d-inline-block">
                    <select
                      className="form-control"
                      style={{ maxWidth: "220px" }}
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
                ) : (
                  <>
                    <a
                      role="button"
                      onClick={() => {
                        if (formTouched) setShowConfirmationModal(true);
                        else setShowTemplates(true);
                      }}
                    >
                      Utilisation d&apos;un template
                    </a>
                    <KeyrosModal
                      title="Utilisation d'un template"
                      show={showConfirmationModal}
                      footer={
                        <>
                          <Button
                            onClick={() => {
                              setShowConfirmationModal(false);
                              setShowTemplates(true);
                            }}
                          >
                            {" "}
                            Continuer{" "}
                          </Button>
                          <Button
                            variant="secondary"
                            onClick={() => setShowConfirmationModal(false)}
                          >
                            Annuler
                          </Button>
                        </>
                      }
                    >
                      <p>
                        En continuant vous perdrez toutes les informations
                        renseignées sur ce nouveau plan
                      </p>
                    </KeyrosModal>
                  </>
                )}
              </>
            )}
          </div>
          {!showTemplates && actionPlan && (
            <Formik initialValues={actionPlan} onSubmit={save}>
              {(formikProps) => {
                formikRef.current = formikProps;
                const { errors, values, touched } = formikProps;
                useEffect(() => {
                  setFormTouched(Object.keys(touched).length > 0);
                }, [touched]);
                return (
                  <Form>
                    <div className="form-group row">
                      <label className="col-form-label col-sm-4 required">
                        Titre du plan
                      </label>
                      <div className="col-8">
                        <FieldWithError
                          name="name"
                          autoFocus
                          required
                          onFocus={(e) => e.currentTarget.select()}
                          className={`form-control`}
                          placeholder="Un titre pour désigner ce plan"
                        />
                      </div>
                    </div>
                    {showStakes && (
                      <>
                        <div className="form-group row">
                          <label className="col-form-label col-sm-3">
                            Type de plan
                          </label>
                          <div className="col-9">
                            <div
                              className="btn-group"
                              role="group"
                              aria-label="Type de plan"
                            >
                              <button
                                type="button"
                                className={`btn btn-sm btn${
                                  !values.stakesRelation ? "" : "-outline"
                                }-dark`}
                                onClick={() => {
                                  values.stakesRelation = "";
                                  setActionPlan({ ...actionPlan });
                                }}
                              >
                                Non lié à des enjeux
                              </button>
                              <button
                                type="button"
                                className={`btn btn-sm btn${
                                  values.stakesRelation === "protect"
                                    ? ""
                                    : "-outline"
                                }-dark`}
                                onClick={() => {
                                  values.stakesRelation = "protect";
                                  setActionPlan({ ...actionPlan });
                                }}
                              >
                                Protège des enjeux
                              </button>
                              <button
                                type="button"
                                className={`btn btn-sm btn${
                                  values.stakesRelation === "apply_to"
                                    ? ""
                                    : "-outline"
                                }-dark`}
                                onClick={() => {
                                  values.stakesRelation = "apply_to";
                                  setActionPlan({ ...actionPlan });
                                }}
                                value="apply_to"
                              >
                                Applicable à des enjeux
                              </button>
                            </div>
                          </div>
                        </div>
                        {values.stakesRelation && (
                          <FieldArray name="impactedFeatures">
                            {({ remove, push }) => (
                              <div className="form-group row">
                                <label className="col-form-label col-sm-4">
                                  {values.stakesRelation === "apply_to"
                                    ? "Peut s'appliquer à"
                                    : "Enjeux protégés"}
                                </label>
                                <div className="col-8 stakes-buttons">
                                  <SearchBar
                                    onSelect={(selected) =>
                                      selectStake(
                                        push,
                                        values.impactedFeatures,
                                        selected
                                      )
                                    }
                                    showPlaceholder={false}
                                    mode="stakes-only"
                                  ></SearchBar>
                                  <TooltipIconButton
                                    tooltipText="Sélectionner sur la carte"
                                    icon={<i className="fas fa-map"></i>}
                                    onClick={() => openMapSelection()}
                                  />
                                </div>
                                <div className="stakes-container col-12">
                                  {(
                                    (!expandFeatures &&
                                      values.impactedFeatures
                                        ?.sort((a, b) => a.prio - b.prio)
                                        .slice(0, 6)) ||
                                    values.impactedFeatures?.sort(
                                      (a, b) => a.prio - b.prio
                                    )
                                  ).map((ft, index) => (
                                    <span
                                      key={`${ft.featureId}-${index}`}
                                      className={`badge rounded-pill bg-${
                                        ft.featureType === "all"
                                          ? "success"
                                          : ["layer", "subLayer"].indexOf(
                                              ft.featureType
                                            ) >= 0
                                          ? "info"
                                          : "secondary"
                                      }`}
                                    >
                                      {ft.label}
                                      &nbsp;&nbsp;|&nbsp;
                                      <a
                                        role="button"
                                        onClick={() => remove(index)}
                                      >
                                        <i className="fas fa-trash"></i>
                                      </a>
                                    </span>
                                  ))}
                                  {!expandFeatures &&
                                    values.impactedFeatures.length > 6 && (
                                      <span className="badge rounded-pill bg-dark ">
                                        <a
                                          role="button"
                                          onClick={() =>
                                            setExpandFeatures(true)
                                          }
                                        >
                                          + {values.impactedFeatures.length - 6}{" "}
                                          autres ...
                                        </a>
                                      </span>
                                    )}
                                  {expandFeatures && (
                                    <span className="badge rounded-pill bg-light text-dark ">
                                      <a
                                        role="button"
                                        onClick={() => setExpandFeatures(false)}
                                      >
                                        Masquer le détail
                                      </a>
                                    </span>
                                  )}
                                </div>
                              </div>
                            )}
                          </FieldArray>
                        )}
                      </>
                    )}
                    {values.stakesRelation !== "_apply_to" && (
                      <div className="form-group row">
                        <label className="col-form-label col-sm-4">
                          Seuil de déclenchement
                        </label>
                        <div className="col-8">
                          {scenarios && (
                            <div
                              style={{
                                display: "flex",
                                gap: "10px",
                                width: "100%",
                                justifyContent: "space-between",
                                alignItems: "center",
                              }}
                            >
                              <div style={{ flexGrow: 1, height: "100%" }}>
                                <Select
                                  isMulti
                                  isClearable={false}
                                  defaultValue={(actionPlan.triggers || []).map(
                                    (s) => {
                                      return { value: s.id, label: s.name };
                                    }
                                  )}
                                  name="triggers"
                                  placeholder="Choisir un scénario..."
                                  options={scenarios.map((s) => ({
                                    value: s.id,
                                    label: s.name,
                                  }))}
                                  value={(values.triggers || []).map((s) => ({
                                    value: s.id,
                                    label: s.name,
                                  }))}
                                  onChange={(newTriggers) => {
                                    const formatted = newTriggers.map((s) => ({
                                      id: s.value,
                                      name: s.label,
                                    }));
                                    formikProps.setFieldValue(
                                      "triggers",
                                      formatted
                                    );
                                  }}
                                  styles={{
                                    control: (provided, { isFocused }) => ({
                                      ...provided,
                                      borderRadius: 0,
                                      boxShadow: isFocused
                                        ? "0 0 0 0.25rem rgba(13, 110, 253, 0.25)"
                                        : "",
                                      border: "none",
                                      minHeight: "28px",
                                      // height: "20px",
                                      fontSize: "13px",
                                      padding: 0,
                                    }),
                                    input: (provided) => ({
                                      ...provided,
                                      alignItems: "center",
                                      display: "flex",
                                      height: "16px",
                                    }),
                                    dropdownIndicator: (provided) => ({
                                      ...provided,
                                      padding: "0 8px",
                                    }),
                                  }}
                                />
                              </div>
                              <TooltipIconButton
                                tooltipText="Ajouter un scenario de référence"
                                icon={<i className="fas fa-plus"></i>}
                                onClick={() => setOpenAddNewScenarioPopup(true)}
                              />
                            </div>
                          )}
                        </div>
                      </div>
                    )}
                    <div className="form-group row">
                      <label className="col-form-label col-sm-4">
                        Durée de mise en place
                      </label>
                      <div className="col-8">
                        <FieldWithError
                          validate={(value) => {
                            if (value && !parseInterval(value))
                              return `Impossible d'interpréter ${value} comme une durée`;
                          }}
                          name="implementationTime"
                          errors={errors}
                          className={`form-control`}
                          placeholder="Le temps incompressible de mise en œuvre"
                        />
                      </div>
                    </div>
                    <div className="form-group row">
                      <label className="col-form-label col-sm-4">
                        Durée de validité
                      </label>
                      <div className="col-8">
                        <FieldWithError
                          validate={(value) => {
                            if (value && !parseInterval(value))
                              return `Impossible d'interpréter ${value} comme une durée`;
                          }}
                          name="validityTime"
                          errors={errors}
                          className={`form-control`}
                          placeholder="La durée d'efficacité potentielle du plan"
                        />
                      </div>
                    </div>
                    <div className="form-group row">
                      <label className="col-form-label col-sm-4">
                        Seuil de validité
                      </label>
                      <div className="col-8">
                        {scenarios && (
                          <div
                            style={{
                              display: "flex",
                              gap: "10px",
                              width: "100%",
                              justifyContent: "space-between",
                              alignItems: "center",
                            }}
                          >
                            <div style={{ flexGrow: 1, height: "100%" }}>
                              <Select
                                isMulti
                                isClearable={false}
                                defaultValue={(
                                  actionPlan.validityTriggers || []
                                ).map((s) => ({
                                  value: s.id,
                                  label: s.name,
                                }))}
                                name="validityTriggers"
                                placeholder="Choisir un scénario..."
                                options={scenarios.map((s) => ({
                                  value: s.id,
                                  label: s.name,
                                }))}
                                value={(values.validityTriggers || []).map(
                                  (s) => ({
                                    value: s.id,
                                    label: s.name,
                                  })
                                )}
                                onChange={(newTriggers) => {
                                  const formatted = newTriggers.map((s) => ({
                                    id: s.value,
                                    name: s.label,
                                  }));
                                  formikProps.setFieldValue(
                                    "validityTriggers",
                                    formatted
                                  );
                                }}
                                styles={{
                                  control: (provided, { isFocused }) => ({
                                    ...provided,
                                    borderRadius: 0,
                                    boxShadow: isFocused
                                      ? "0 0 0 0.25rem rgba(13, 110, 253, 0.25)"
                                      : "",
                                    border: "none",
                                    minHeight: "28px",
                                    fontSize: "13px",
                                    padding: 0,
                                  }),
                                  input: (provided) => ({
                                    ...provided,
                                    alignItems: "center",
                                    display: "flex",
                                    height: "16px",
                                  }),
                                  dropdownIndicator: (provided) => ({
                                    ...provided,
                                    padding: "0 8px",
                                  }),
                                }}
                              />
                            </div>
                            <TooltipIconButton
                              tooltipText="Ajouter un scenario de référence"
                              icon={<i className="fas fa-plus"></i>}
                              onClick={() => setOpenAddNewScenarioPopup(true)}
                            />
                          </div>
                        )}
                      </div>
                    </div>

                    <div className="form-group row">
                      <label className="col-form-label col-sm-4">
                        Commentaire
                      </label>
                      <div className="col-8">
                        <RichTextInput
                          value={values.comment}
                          onChange={(value) =>
                            formikRef.current?.setFieldValue?.("comment", value)
                          }
                          placeholder="Plus de détails sur ce plan"
                        />
                      </div>
                    </div>
                    <div className="form-group row">
                      <label className="col-form-label col-sm-4">
                        Coût de mise en œuvre
                      </label>
                      <div className="col-5">
                        <FieldWithError
                          as="input"
                          type="number"
                          name="cost"
                          className={`form-control`}
                        />
                      </div>
                      <div className="col-3">
                        <Field
                          className="form-control"
                          component="select"
                          name="costUnit"
                        >
                          <option>€</option>
                          <option>€/hr</option>
                          <option>€/jr</option>
                          <option>€/personne</option>
                          <option>€/h.personne</option>
                          <option>€/jr.personne</option>
                        </Field>
                      </div>
                    </div>

                    <h2 className="mb-2 mt-5">Actions</h2>

                    <FieldArray name="actions">
                      {({ remove, push, move }) => (
                        <div className="row actions" key="actions">
                          <div className="col-12" id="actions-list">
                            {actionTemplates && values.actions.length > 0 && (
                              <DraggableList<ActionModel, void, ActionItem>
                                list={values.actions}
                                itemKey="id"
                                template={ActionItem}
                                onMoveEnd={(actions, b, oldIndex, newIndex) => {
                                  move(oldIndex, newIndex);
                                  actionPlan.actions = actions.slice();
                                  setActionIndex(actionPlan);
                                }}
                                commonProps={{
                                  remove: (action) => {
                                    const index = values.actions.findIndex(
                                      (a) => a === action
                                    );
                                    remove(index);
                                    values.actions.splice(index, 1);
                                    setActionIndex(values);
                                  },
                                  actionTemplates: actionTemplates,
                                  crisisCells: crisisCells,
                                }}
                                container={() =>
                                  document.getElementById("actions-list")
                                }
                              ></DraggableList>
                            )}
                            <div className="row">
                              <div className="col-sm-8 offset-sm-4">
                                <div className="col-sm-12">
                                  <div className="btn-group dropup">
                                    <button
                                      className="btn btn-secondary dropdown-toggle"
                                      data-bs-toggle="dropdown"
                                      aria-expanded="false"
                                    >
                                      + Ajouter une action
                                    </button>
                                    <div className="dropdown-menu">
                                      {actionTemplates &&
                                        Object.keys(
                                          actionTemplates.templates
                                        ).map((key) => {
                                          const template =
                                            actionTemplates.templates[key];
                                          return (
                                            <a
                                              className="dropdown-item"
                                              onClick={() =>
                                                push({
                                                  id: -(
                                                    values.actions.length + 1
                                                  ),
                                                  title:
                                                    key === "custom"
                                                      ? ""
                                                      : template.label,
                                                  specifications:
                                                    Object.fromEntries(
                                                      template.fields.map(
                                                        (field) => [
                                                          field,
                                                          undefined,
                                                        ]
                                                      )
                                                    ),
                                                  index: values.actions.length,
                                                  type: key,
                                                  crisisCells: [],
                                                })
                                              }
                                              key={`action-template-${key}`}
                                            >
                                              {template.label}
                                            </a>
                                          );
                                        })}
                                    </div>
                                  </div>
                                </div>
                              </div>
                            </div>
                          </div>
                        </div>
                      )}
                    </FieldArray>
                    <div className="row justify-content-center align-items-center mt-3">
                      <button
                        type="submit"
                        className="btn-save dark-btn"
                        style={{ width: "auto" }}
                      >
                        Enregistrer le plan d&apos;action
                      </button>
                    </div>
                  </Form>
                );
              }}
            </Formik>
          )}
        </div>
      )}
      {openSelectionPopup && (
        <MapSelectionModal
          mapId={mapId as string}
          onClose={() => onCancelSelection()}
          onValidate={() => onValidateSelection()}
        />
      )}
      {openAddNewScenarioPopup && (
        <CreateScenarioModal
          organisationId={organisationId}
          stations={stations}
          hazards={hazards}
          onClose={() => setOpenAddNewScenarioPopup(false)}
          onValidate={(newScenario) => onValidateCreateScenario(newScenario)}
        />
      )}
    </>
  );
};
export default ActionPlan;
