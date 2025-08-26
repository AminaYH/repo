import axios from "axios";
import React, { useCallback, useEffect, useState } from "react";
import AsyncSelect from "react-select/async";
import { debounce, suppressReservedKeys } from "../Utils";
import { CustomCellEditorProps } from "ag-grid-react";
import LocationRenderer from "./LocationRenderer";

export interface Location {
  id: number;
  label: string;
  type: string;
  center: string;
  bounding_box: string;
}

const customStyles = {
  control: (provided) => ({
    // none of react-select's styles are passed to <Control />
    ...provided,
    width: "600px",
    height: "20px",
    border: "2px solid rgb(39, 44, 51, 1)",
    margin: "0px",
    padding: "0px",
  }),
  menu: (provided) => ({
    // none of react-select's styles are passed to <Control />
    ...provided,
    // width: '600px',
    zIndex: 60,
  }),
  option: (provided, state) => ({
    ...provided,
    padding: 10,
    // width: 590,
  }),
  singleValue: (provided, state) => {
    const opacity = state.isDisabled ? 0.5 : 1;
    const transition = "opacity 300ms";

    return { ...provided, opacity, transition };
  },
};

export const locationCell = (
  isAdmin: boolean,
  choicesEndpoint: string | boolean | undefined = undefined
) => {
  return {
    field: "location",
    editable: isAdmin,
    headerName: "Localisation",
    flex: 3,
    minWidth: 300,
    cellRenderer: LocationRenderer,
    suppressKeyboardEvent: suppressReservedKeys,
    cellEditor:
      choicesEndpoint !== undefined && LocationEditor(choicesEndpoint),
    cellEditorPopup: choicesEndpoint !== undefined,
    comparator: (valueA, valueB, _nodeA, _nodeB, _isDescending) => {
      if (valueA.label == valueB.label) return 0;
      return valueA.label > valueB.label ? 1 : -1;
    },
    filterValueGetter: (params) => {
      return params.data.location?.label;
    },
    tooltipValueGetter: (p) => p.value?.label,
  };
};

const LocationEditor = (url_existings) => {
  return ({ value, onValueChange, stopEditing }: CustomCellEditorProps) => {
    const [selectedLocation, setSelectedLocation] = useState(value);
    const [existingLocations, setExistingLocations] = useState([]);
    useEffect(() => {
      if (!url_existings) return;
      axios
        .get(url_existings)
        .then(({ data }) => {
          setExistingLocations(data.map(buildLocationResult));
        })
        .catch((err) => {
          console.error(err);
        });
    }, []);

    const buildLocationResult = (location) => {
      const labels = location.label.split(" - ");
      return {
        value: location,
        label: (
          <div className="search-result sm">
            <img
              src={`/layers/${location.layerId || location.layer_id}/icon.svg`}
            />
            {location.label}
          </div>
        ),
      };
    };

    const searchLocation = (inputValue) => {
      if (inputValue.length < 3) {
        Promise.resolve(existingLocations);
      }
      const queryParams = new URLSearchParams(location.search);
      return axios
        .get(
          "/features/search.json?q=" +
            inputValue +
            "&res_format=simple" +
            (queryParams.get("oid") ? "&oid=" + queryParams.get("oid") : "")
        )
        .then(({ data }) => {
          return data.map(buildLocationResult);
        })
        .catch((err) => {
          console.error(err);
        });
    };
    const debouncedSearch = useCallback(
      debounce((inputValue: string, callback: (options: any) => void) => {
        searchLocation(inputValue).then((options) => callback(options));
      }, 250),
      []
    );

    const handleChange = ({ value }) => {
      setSelectedLocation(value);
      onValueChange(value);
      stopEditing();
    };

    return (
      <AsyncSelect
        onChange={handleChange}
        placeholder="Rechercher ..."
        noOptionsMessage={() => "Aucune entrée correspondante"}
        loadingMessage={() => "Chargement ..."}
        cacheOptions
        autoFocus
        menuIsOpen={true}
        styles={customStyles}
        defaultOptions={existingLocations}
        loadOptions={debouncedSearch}
        value={selectedLocation}
      />
    );
  };
};
export default LocationEditor;
