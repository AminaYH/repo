import React from "react";
import NestedForm from "../Form/NestedForm";
import { FieldWithError } from "../Form/Error";
import { Field, Form } from "formik";
import Select, { Option } from "react-select";
import axios from "axios";
import LocationSearch from "../Inventory/LocationSearch";
import FacilitiesForm from "./FacilitiesForm";
import { SERVICES_CHOICES } from ".";
import SelectField from "../Form/SelectField";

export const EmptyShelter = {
  location: {},
  accommodationCapacity: undefined,
  mealCapacity: undefined,
  facilities: [],
  services: [],
  comment: undefined,
};

export const CreateShelterForm = ({ initialValues, afterCreate }) => {
  const createShelter = async (values) => {
    values["location_id"] = values["location"].id;
    values["location_type"] = values["location"].type;
    const queryParams = new URLSearchParams(location.search);
    if (queryParams.get("oid"))
      values["organisation_id"] = parseInt(queryParams.get("oid"));
    return axios
      .post("/shelters.json", values)
      .then(({ data }) => {
        if (afterCreate) afterCreate(data);
      })
      .catch((err) => console.error(err.data));
  };
  return (
    <NestedForm initialValues={initialValues} onSubmit={createShelter}>
      <Form>
        <div className="form-group mb-3">
          <label className="required">Localisation</label>
          <div>
            <LocationSearch name="location" />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Capacité d'hébergement</label>
          <div>
            <FieldWithError
              name="accommodationCapacity"
              type="number"
              className={`form-control form-control-sm`}
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Capacité de repas</label>
          <div>
            <FieldWithError
              name="mealCapacity"
              type="number"
              className={`form-control form-control-sm`}
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Équipements</label>
          <div>
            <FacilitiesForm name="facilities" />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Services disponibles</label>
          <div>
            <Field
              component={SelectField}
              placeholder="Selectionner les services disponibles..."
              isMulti
              flat
              closeMenuOnSelect={false}
              name="services"
              options={SERVICES_CHOICES.map((v) => {
                return { value: v, label: v };
              })}
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Commentaire</label>
          <div>
            <FieldWithError
              name="comment"
              as="textarea"
              className={`form-control form-control-sm`}
              placeholder="Tout autre specification utile sur l'utilisation de ce lieu comme lieu d'hébergement"
            />
          </div>
        </div>
        <div className="form-group float-end">
          <button type="submit" className="btn btn-dark btn-sm">
            Créer ce lieu de refuge
          </button>
        </div>
      </Form>
    </NestedForm>
  );
};
