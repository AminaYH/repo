import React, { useEffect, useState } from "react";
import { useSelectionStore, useMapStore } from "../../store";
import { FieldWithError } from "../Form/Error";
import { FieldArray, Form, Formik } from "formik";
import OneToFiveInput from "./OneToFiveInput";
import axios from "axios";
import { Toast } from "../Toast";
import { Contact } from "../Directory";
import ContactSearch from "../ActionPlan/ContactSearch";
import PopulationTypeField from "./PopulationTypeField";
import StakeActionPlan from "./StakeActionPlan";
import { ActionPlanModel } from "../ActionPlan/models";

export interface FeatureConfigModel {
  criticality: number | undefined;
  hazard_limitation: number | undefined;
  affected_population: number | undefined;
  affected_population_attributes: [];
  repair_cost: number | undefined;
  repair_delay: number | undefined;
  contacts: Contact[];
  action_plans: ActionPlanModel[];
  organigram: string;
  comments: string;
  label: string;
}
const emptyFeatureConfig = (): FeatureConfigModel => ({
  criticality: undefined,
  hazard_limitation: undefined,
  affected_population: undefined,
  affected_population_attributes: [],
  repair_cost: undefined,
  repair_delay: undefined,
  contacts: [],
  action_plans: [],
  organigram: "",
  comments: "",
  label: "",
});
const StakeConfig = () => {
  const editingStakes = useSelectionStore((state) => state.editingStakes);
  const setEditingStakes = useSelectionStore((state) => state.setEditingStakes);
  const selectedStakes = useSelectionStore((state) => state.selectedStakes);
  const setSelectedStakes = useSelectionStore(
    (state) => state.setSelectedStakes
  );
  const reloadVectorTileSourceFromLayer = useMapStore(
    (state) => state.reloadVectorTileSourceFromLayer
  );

  const [featureConfig, setFeatureConfig] =
    useState<FeatureConfigModel>(emptyFeatureConfig);
  const [tab, setTab] = useState("characteristics");
  const [editableColumns, setEditableColumns] = useState<string[]>([]);

  const closePopup = () => {
    setEditingStakes([]);
  };

  const save = async (values) => {
    const csrfToken = document.querySelector<any>("[name=csrf-token]").content;
    axios.defaults.headers.common["X-CSRF-TOKEN"] = csrfToken;
    axios.defaults.headers.common["Key-Inflection"] = "camel";

    const params = { ...values };
    if (
      params["affected_population_attributes"] &&
      !params["affected_population_attributes"].length
    )
      params["affected_population_attributes"] = undefined;
    params["contacts"] = params["contacts"]
      .filter((c) => c.editable)
      .map((c) => c.id || c.value);
    const url = `/features/update_bulk.json`;
    params["ids"] = editingStakes;
    console.log("params", params);

    return axios
      .post(url, params)
      .then(({ data: { label } }) => {
        Toast.success({ title: <p>Configuration enregistrée</p> });

        if (label) {
          const newSelectedStakes = selectedStakes.map((stake) => ({
            ...stake,
            label,
          }));
          setSelectedStakes([...newSelectedStakes]);
          reloadVectorTileSourceFromLayer(parseInt(selectedStakes[0].layerId));
        }

        closePopup();
      })
      .catch((err) => Toast.error({ title: <p>Erreur</p>, text: err.data }));
  };

  useEffect(() => {
    if (!editingStakes?.length) return;
    const csrfToken = document.querySelector<any>("[name=csrf-token]").content;
    axios.defaults.headers.common["X-CSRF-TOKEN"] = csrfToken;
    axios.defaults.headers.common["Key-Inflection"] = "camel";

    const url = `/features/edit_bulk.json`;
    const params = { ids: editingStakes };
    axios.post(url, params).then(({ data }) => {
      for (const k in data.common_values)
        if (data.common_values[k] === null) data.common_values[k] = "";
      setEditableColumns(data.editable_columns);
      Object.assign(featureConfig, data.common_values);
      if (featureConfig.affected_population)
        featureConfig.affected_population = Math.abs(
          featureConfig.affected_population
        );
      setFeatureConfig({ ...featureConfig });
    });
  }, [editingStakes]);

  useEffect(() => {
    setEditableColumns(undefined);
    setFeatureConfig(emptyFeatureConfig);
  }, [editingStakes]);

  const DisabledNotice = ({ column }) => {
    return (
      editableColumns.indexOf(column) < 0 && (
        <div className="col">
          <small>
            Les infrastructures sélectionnées contiennent des valeurs
            différentes pour ce champ.{" "}
            <button
              className="btn btn-sm btn-link"
              onClick={() => setEditableColumns([...editableColumns, column])}
            >
              ⚠️ Forcer tout de même la mise à jour
            </button>
          </small>
        </div>
      )
    );
  };

  return (
    <>
      {editingStakes.length > 0 && (
        <div
          className="modal-backdrop show"
          style={{ zIndex: 100 }}
          onClick={() => closePopup()}
        ></div>
      )}
      {editableColumns && (
        <div
          className={`config-modal ${
            editingStakes.length > 0 ? "visible" : ""
          }`}
        >
          <div className="config-modal-header">
            <div className="float-end">
              {tab === "characteristics" && (
                <button form="characteristics" className="save-btn dark-btn">
                  Enregistrer
                </button>
              )}
              <i
                className="fas fa-times icon-btn close-btn"
                onClick={() => closePopup()}
              ></i>
            </div>
            <h2>
              Configurer{" "}
              {editingStakes.length === 1
                ? '"' + featureConfig.label + '"'
                : editingStakes.length + " infrastructures"}
            </h2>
            <div className="config-header-tabs">
              <div
                className={`config-header-tab ${
                  tab == "characteristics" ? "selected" : ""
                }`}
                onClick={() => setTab("characteristics")}
              >
                <i className="fas fa-map-marker-alt"></i> Caractéristiques
              </div>
              <div
                className={`config-header-tab ${
                  tab == "action-plans" ? "selected" : ""
                }`}
                onClick={() => setTab("action-plans")}
              >
                <i className="fas fa-broadcast-tower"></i> Plans d&lsquo;actions
              </div>
            </div>
          </div>
          <div className="config-modal-contents">
            <div className="config-modal-contents-container">
              {tab === "characteristics" && (
                <Formik initialValues={featureConfig} onSubmit={save}>
                  {({ values }) => (
                    <Form id="characteristics">
                      <div
                        className={`form-group row ${
                          editableColumns.indexOf("label") < 0 ? "disabled" : ""
                        }`}
                      >
                        <label className="col-form-label col-sm-6">
                          Nom de l&lsquo;infrastructure
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="label"
                            disabled={editableColumns.indexOf("label") < 0}
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Échelle de criticité
                        </label>
                        <div className="col-6">
                          <OneToFiveInput
                            disabled={
                              editableColumns.indexOf("criticality") < 0
                            }
                            name="criticality"
                          />
                        </div>
                        <DisabledNotice column="criticality"></DisabledNotice>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Hauteur d&lsquo;eau maximale admise (cm)
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="hazard_limitation"
                            disabled={
                              editableColumns.indexOf("hazard_limitation") < 0
                            }
                            type="number"
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                        <DisabledNotice column="hazard_limitation"></DisabledNotice>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Population
                          {/* affectée par un dysfonctionnement */}
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="affected_population"
                            disabled={
                              editableColumns.indexOf("affected_population") < 0
                            }
                            type="number"
                            min="0"
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                        <DisabledNotice column="affected_population"></DisabledNotice>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Type de population affectée
                        </label>
                        <div className="col-6">
                          <PopulationTypeField
                            name="affected_population_attributes"
                            disabled={
                              editableColumns.indexOf(
                                "affected_population_attributes"
                              ) < 0
                            }
                          />
                        </div>
                        <DisabledNotice column="affected_population_attributes"></DisabledNotice>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Coût de réparation (€)
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="repair_cost"
                            disabled={
                              editableColumns.indexOf("repair_cost") < 0
                            }
                            type="number"
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                        <DisabledNotice column="repair_cost"></DisabledNotice>
                      </div>
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Délai de réparation (jours)
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="repair_delay"
                            disabled={
                              editableColumns.indexOf("repair_delay") < 0
                            }
                            type="number"
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                        <DisabledNotice column="repair_delay"></DisabledNotice>
                      </div>
                      {editableColumns.indexOf("contacts") >= 0 && (
                        <div className="form-group row">
                          <label className="col-form-label col-sm-6">
                            Contacts
                          </label>
                          <div className="col-6">
                            <FieldArray name="contacts">
                              {({ remove, push }) => (
                                <div className="contacts">
                                  {values.contacts.map((contact, index) => (
                                    <div className="contact" key={index}>
                                      <div className="contact-header">
                                        <span>Contact nº{index + 1}</span>
                                        {contact.editable && (
                                          <button
                                            type="button"
                                            className="btn btn-sm btn-outline-danger btn-trash"
                                            onClick={() => remove(index)}
                                          >
                                            <i className="fas fa-trash"></i>
                                          </button>
                                        )}
                                      </div>
                                      {contact.editable ? (
                                        <ContactSearch
                                          name={`contacts.${index}`}
                                          value={contact || undefined}
                                        />
                                      ) : (
                                        <div>
                                          <input
                                            type="hidden"
                                            name={`contacts.${index}`}
                                          />
                                          {contact.firstName} {contact.lastName}{" "}
                                          {contact.title
                                            ? "(" + contact.title + ")"
                                            : ""}
                                        </div>
                                      )}
                                    </div>
                                  ))}
                                  <a onClick={() => push({ editable: true })}>
                                    + Ajouter un contact
                                  </a>
                                </div>
                              )}
                            </FieldArray>
                          </div>
                        </div>
                      )}
                      {/* <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Organigrammes
                        </label>
                        <div className="col-6"></div>
                      </div> */}
                      <div className="form-group row">
                        <label className="col-form-label col-sm-6">
                          Commentaires
                        </label>
                        <div className="col-6">
                          <FieldWithError
                            name="comments"
                            disabled={editableColumns.indexOf("comments") < 0}
                            as="textarea"
                            className={`form-control`}
                            placeholder=""
                          />
                        </div>
                        <DisabledNotice column="comments"></DisabledNotice>
                      </div>
                    </Form>
                  )}
                </Formik>
              )}
              {tab === "action-plans" && (
                <StakeActionPlan
                  featureConfig={featureConfig}
                  onUpdateConfig={setFeatureConfig}
                  editingStakes={editingStakes}
                ></StakeActionPlan>
              )}
            </div>
          </div>
        </div>
      )}
    </>
  );
};
export default StakeConfig;
