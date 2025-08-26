import React, { useEffect, useState } from "react";
import NestedForm from "../Form/NestedForm";
import { FieldWithError } from "../Form/Error";
import { Form } from "formik";
import axios from "axios";
import LocationSearch from "../Inventory/LocationSearch";

import { flatten } from "../Utils";
import { Vehicle } from ".";

export const EmptyVehicle = {
  name: undefined,
  fuel: undefined,
  range: undefined,
  hazardLimitation: undefined,
  plateNumber: undefined,
  passengers: undefined,
  licenseRequired: undefined,
  comment: undefined,
  location: undefined,
};

export const CreateVehicleForm = ({ initialValues, afterCreate=undefined }) => {
  const [newVehicle, setNewVehicle] = useState<Vehicle>(initialValues);

  const createVehicle = async (values) => {
    if (values["location"]) {
      values["location_id"] = values["location"].id;
      values["location_type"] = values["location"].type;
    }
    const queryParams = new URLSearchParams(location.search);
    if (queryParams.get("oid"))
      values["organisation_id"] = parseInt(queryParams.get("oid"));
    return axios
      .post("/vehicles.json", values)
      .then(({ data }) => {
        afterCreate(data);
      })
      .catch((err) => console.error(err.data));
  };
  return (
    <NestedForm initialValues={initialValues} onSubmit={createVehicle}>
      <Form>
        <div className="form-group mb-3">
          <label className="required">Désignation</label>
          <div>
            <FieldWithError
              name="name"
              className={`form-control form-control-sm`}
              placeholder="Marque, modéle, spécificité"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Immatriculation</label>
          <div>
            <FieldWithError
              name="plateNumber"
              className={`form-control form-control-sm`}
              placeholder="Numéro d'immatriculation"
            />
          </div>
        </div>
        <div className="row">
          <div className="form-group mb-3 col-md-6">
            <label>Nombre de passagers</label>
            <div>
              <FieldWithError
                name="passengers"
                type="number"
                className={`form-control form-control-sm`}
                placeholder="Passagers transportables"
              />
            </div>
          </div>
          <div className="form-group mb-3 col-md-6">
            <label>Permis requis</label>
            <div>
              <FieldWithError
                name="licenseRequired"
                className={`form-control form-control-sm`}
                placeholder="ou compétences requises"
              />
            </div>
          </div>
        </div>
        <div className="row">
          <div className="form-group mb-3 col-md-6">
            <label>Carburant</label>
            <div>
              <FieldWithError
                name="fuel"
                className={`form-control form-control-sm`}
                placeholder="Type de carburant"
              />
            </div>
          </div>
          <div className="form-group mb-3 col-md-6">
            <label>Autonomie (km)</label>
            <div>
              <FieldWithError
                name="range"
                type="number"
                className={`form-control form-control-sm`}
                placeholder="Autonomie kilométrique"
              />
            </div>
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Lieu de stockage</label>
          <div>
            <LocationSearch name="location" />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Limite de hauteur d'eau (cm)</label>
          <div>
            <FieldWithError
              name="hazardLimitation"
              className={`form-control form-control-sm`}
              placeholder="Limite de hauteur d'eau pour rester fonctionnel"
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
              placeholder="Tout autre précision utile sur ce véhicule"
            />
          </div>
        </div>
        <div className="form-group float-end">
          <button type="submit" className="btn btn-dark btn-sm">
            Créer le véhicule
          </button>
        </div>
      </Form>
    </NestedForm>
  );
};
