import React from "react";
import NestedForm from "../Form/NestedForm";
import { FieldWithError } from "../Form/Error";
import { Form } from "formik";
import axios from "axios";

export const EmptyContact = {
  firstName: undefined,
  lastName: undefined,
  id: undefined,
  title: undefined,
  phone: undefined,
  altPhone: undefined,
  email: undefined,
  tags: [],
};

export const CreateContactForm = ({ initialValues, afterCreate }) => {
  const createContact = async (values) => {
    const queryParams = new URLSearchParams(location.search);
    if (queryParams.get("oid") || localStorage.currentOrg)
      values["organisation_id"] = parseInt(
        queryParams.get("oid") || localStorage.currentOrg
      );
    return axios
      .post("/contacts.json", values)
      .then(({ data }) => {
        if (afterCreate) afterCreate(data);
      })
      .catch((err) => console.error(err.data));
  };
  return (
    <NestedForm initialValues={initialValues} onSubmit={createContact}>
      <Form>
        <div className="form-group mb-3">
          <label className="required">Prénom</label>
          <div>
            <FieldWithError
              name="firstName"
              className={`form-control form-control-sm`}
              placeholder="Prénom"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label className="required">Nom</label>
          <div>
            <FieldWithError
              name="lastName"
              className={`form-control form-control-sm`}
              placeholder="Nom de famille"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Fonction</label>
          <div>
            <FieldWithError
              name="title"
              className={`form-control form-control-sm`}
              placeholder="Fonction"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Téléphone</label>
          <div>
            <FieldWithError
              name="phone"
              className={`form-control form-control-sm`}
              placeholder="Numéro de téléphone"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>E-Mail</label>
          <div>
            <FieldWithError
              name="email"
              type="email"
              className={`form-control form-control-sm`}
              placeholder="Courrier électronique"
            />
          </div>
        </div>
        <div className="form-group float-end">
          <button type="submit" className="btn btn-dark btn-sm">
            Créer le contact
          </button>
        </div>
      </Form>
    </NestedForm>
  );
};
