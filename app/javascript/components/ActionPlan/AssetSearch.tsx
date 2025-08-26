import axios from "axios";
import { useField } from "formik";
import React, { useEffect, useState } from "react";
import AsyncCreatableSelect from "react-select/async-creatable";
import { Asset } from "../Inventory";

import { CreateAssetForm, EmptyAsset } from "../Inventory/CreateAssetForm";
import { organisationAugmentedUrl } from "../../utils";

interface SelectedAsset {
  value: number;
  label: JSX.Element;
}

const AssetSearch = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;
  const [creating, setCreating] = useState(false);
  const [selectedAsset, setSelectedAsset] = useState<SelectedAsset>();
  const [newAsset, setNewAsset] = useState<Asset>(EmptyAsset);

  useEffect(() => {
    if (value)
      axios
        .get(`/assets/${value}.json`)
        .then(({ data }) => {
          return setSelectedAsset(buildAssetResult(data));
        })
        .catch((err) => {
          console.error(err);
        });
  }, []);

  const buildAssetResult = (asset) => {
    return {
      value: asset?.id,
      label: asset && (
        <div>
          <b>{asset.assetType}</b>
          <br />
          <i>{asset.identifier}</i>
        </div>
      ),
    };
  };

  const searchAsset = (inputValue) => {
    if (inputValue.length < 3) {
      return Promise.resolve([]);
    }

    return axios
      .get(organisationAugmentedUrl("/assets/search.json?q=" + inputValue))
      .then(({ data }) => {
        return data.map(buildAssetResult);
      })
      .catch((err) => {
        console.error(err);
      });
  };

  const handleCreate = (inputValue: string) => {
    setCreating(true);
    newAsset.assetType = inputValue;

    setNewAsset({ ...newAsset });
  };

  const onCreateAsset = (asset) => {
    setCreating(false);
    setNewAsset(EmptyAsset);
    setSelectedAsset(buildAssetResult(asset));
    setValue(asset.id);
  };

  return (
    <>
      {!creating ? (
        <AsyncCreatableSelect
          name={field.name}
          onChange={(asset) => {
            if (asset == null) return;
            setValue(asset.value);
            setSelectedAsset(asset);
          }}
          placeholder="Rechercher ..."
          noOptionsMessage={({ inputValue }) =>
            inputValue.length
              ? "Aucune entrée correspondante"
              : "Commencer à taper pour rechercher du matériel"
          }
          formatCreateLabel={(value) => (
            <span>
              Ajouter: "<b>{value}</b>" à l'inventaire
            </span>
          )}
          onCreateOption={handleCreate}
          loadingMessage={() => "Chargement ..."}
          cacheOptions
          loadOptions={searchAsset}
          styles={{ menu: (provided) => ({ ...provided, position: "sticky" }) }}
          value={selectedAsset}
        />
      ) : (
        <CreateAssetForm
          initialValues={newAsset}
          afterCreate={onCreateAsset}
        ></CreateAssetForm>
      )}
    </>
  );
};
export default AssetSearch;
