import React, { useEffect, useState } from "react";
import NestedForm from "../Form/NestedForm";
import { FieldWithError } from "../Form/Error";
import { Form, useField } from "formik";
import axios from "axios";
import CreatableSelect from "react-select/creatable";
import LocationSearch from "./LocationSearch";

import { Asset } from ".";

export const EmptyAsset = {
  assetType: undefined,
  identifier: undefined,
  id: undefined,
  timeEfficient: undefined,
  hazardLimitation: undefined,
  comment: undefined,
  location: undefined,
};

export const AssetTypeSelect = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { setValue, setTouched, setError } = helpers;

  const setFieldProps = (selectedOption) => {
    setValue(selectedOption?.value);
    setTouched(true);
    setError(undefined);
  };

  return (
    <CreatableSelect
      onChange={(selectedOption) => setFieldProps(selectedOption)}
      isClearable
      styles={{
        placeholder: (base) => ({
          ...base,
          maxHeight: 26,
          textWrap: "nowrap",
        }),
      }}
      defaultValue={
        meta.value?.value
          ? meta.value
          : { value: meta.value, label: meta.value }
      }
      placeholder="Générateur électrique, pompe hydraulique, ..."
      formatCreateLabel={(value) => <span>{value}</span>}
      {...props}
    />
  );
};

export const CreateAssetForm = ({ initialValues, afterCreate }) => {
  const [assetTypes, setAssetTypes] = useState<string[]>([]);
  const [newAsset, setNewAsset] = useState<Asset>(initialValues);

  useEffect(() => {
    axios
      .get<string[]>(`/assets/asset_types.json`)
      .then(({ data }) => {
        setAssetTypes(data);
      })
      .catch((err) => {
        console.error(err);
      });
  }, []);

  const createAsset = async (values) => {
    if (values["location"]) {
      values["location_id"] = values["location"].id;
      values["location_type"] = values["location"].type;
    }
    const queryParams = new URLSearchParams(location.search);
    if (queryParams.get("oid"))
      values["organisation_id"] = parseInt(queryParams.get("oid"));
    return axios
      .post("/assets.json", values)
      .then(({ data }) => {
        afterCreate(data);
      })
      .catch((err) => console.error(err.data));
  };

  return (
    <NestedForm initialValues={initialValues} onSubmit={createAsset}>
      <Form>
        <div className="form-group mb-3">
          <label className="required">Type de matériel</label>
          <div>
            <AssetTypeSelect
              name="assetType"
              options={assetTypes.map((a) => {
                return { label: a, value: a };
              })}
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Identification</label>
          <div>
            <FieldWithError
              name="identifier"
              className={`form-control form-control-sm`}
              placeholder="Numéro de série, identifiant unique"
            />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Lieu de stockage</label>
          <div>
            <LocationSearch name="location" />
          </div>
        </div>
        <div className="form-group mb-3">
          <label>Durée d'efficacité/autonomie</label>
          <div>
            <FieldWithError
              name="timeEfficient"
              className={`form-control form-control-sm`}
              placeholder="Durée utile avant qu'une action ne soit nécéssaire"
            />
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
              placeholder="Tout autre précision utile sur ce matériel (puissance, débit de pompage,...)"
            />
          </div>
        </div>
        <div className="form-group float-end">
          <button type="submit" className="btn btn-dark btn-sm">
            Créer le matériel
          </button>
        </div>
      </Form>
    </NestedForm>
  );
};
