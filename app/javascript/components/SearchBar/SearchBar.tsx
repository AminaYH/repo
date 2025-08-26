import React, { useState, useCallback, useEffect } from "react";
import { useSelectionStore } from "../../store";
import AsyncSelect from "react-select/async";
import Axios from "axios";

import { debounce } from "../Utils";

const SearchBar = ({
  showPlaceholder = true,
  mode = "stakes-address",
  onSelect = undefined,
}: {
  showPlaceholder?: boolean;
  mode?: string;
  onSelect?: (any) => void;
}) => {
  const setSelected = useSelectionStore((state) => state.setSelected);

  const customStyles = {
    control: (provided, { isFocused }) => ({
      ...provided,
      width: showPlaceholder ? (isFocused ? "400px" : "180px") : "100%",
      maxWidth: "100vw",
      height: showPlaceholder ? "20px" : "20px",
      borderRadius: showPlaceholder
        ? isFocused
          ? "0"
          : "20px"
        : isFocused
        ? "0px"
        : "0px",
      boxShadow: showPlaceholder
        ? ""
        : isFocused
        ? "0 0 0 0.25rem rgba(13, 110, 253, 0.25)"
        : "",
      border: showPlaceholder ? "1px solid hsl(0, 0%, 80%)" : "none",
      zIndex: "9",
      margin: "0px",
      padding: "0px",
      fontSize: showPlaceholder ? "16px" : "13px",
      minHeight: showPlaceholder ? "36px" : "28px",
      paddingLeft: showPlaceholder ? "10px" : "8px",
      overflowX: "visible",
      marginLeft: "auto",
      // transition:
    }),

    menu: (provided) => ({
      // none of react-select's styles are passed to <Control />
      ...provided,
      width: "400px",
      maxWidth: "100vw",
      zIndex: 60,
      borderRadius: "2px",
    }),
    input: (provided) => ({
      ...provided,
      alignItems: "center",
      display: "flex",
      width: "200%",
      height: showPlaceholder ? "26px" : "16px",
    }),
    placeholder: (provided) => ({ ...provided }),
    option: (provided) => ({
      ...provided,
      padding: 10,
      textAlign: "left",
      // width: 590,
    }),
    singleValue: (provided, state) => {
      const opacity = state.isDisabled ? 0.5 : 1;
      const transition = "opacity 300ms";

      return { ...provided, opacity, transition };
    },
    indicatorSeparator: (provided) => ({
      ...provided,
      display: "none",
    }),
    indicatorContainer: (provided) => ({
      ...provided,
      display: "none",
    }),
  };
  const queryParams = new URLSearchParams(location.search);
  const oid = queryParams.get("oid");
  const mapId = location.pathname.startsWith("/maps/")
    ? parseInt(location.pathname.replace("/maps/", ""))
    : queryParams.get("map");

  const [value, setValue] = useState("search");
  const [layersOptions, setLayersOptions] = useState([
    {
      value: "all",
      searchable: "tou",
      label: <div className="search-result">Tous les enjeux du territoire</div>,
      text: "Tous les enjeux du territoire",
    },
  ]);
  const [prefetchedOptions, setPrefetchedOptions] = useState([]);

  useEffect(() => {
    if (mode === "stakes-only") {
      Axios.get("/layers/stakes.json", {
        params: {
          map: mapId,
          children: true,
        },
      }).then(({ data }) => {
        data.forEach((l) =>
          layersOptions.push({
            value: "layer-" + l.id,
            searchable: l.name
              .toLowerCase()
              .normalize("NFD")
              .replace(/[\u0300-\u036f]/g, ""),
            label: (
              <div className="search-result">
                Tous les enjeux de type: {l.name}
              </div>
            ),
            text: `Tous les enjeux de type: ${l.name}`,
          })
        );
        setLayersOptions([...layersOptions]);
      });
    }
  }, [mode]);

  const featureOption = (result) => {
    const key = result.Key || result.ogcFid || result.id;
    return {
      feature: result,
      value: key,
      label: (
        <div className="search-result">
          <img src={`/layers/${result.layerId}/icon.svg`} /> {result.label}
        </div>
      ),
    };
  };

  const searchFeatures = (inputValue) => {
    if (inputValue.length < 3) {
      const rawLastSearchFromLocalStorage = localStorage.getItem(
        mapId + "-lastSearched"
      );
      const lastSearch = rawLastSearchFromLocalStorage
        ? JSON.parse(rawLastSearchFromLocalStorage)
        : [];
      let res = [];
      if (mode === "stakes-only")
        res = layersOptions
          .filter(
            (l) =>
              l.searchable.indexOf(
                inputValue
                  .toLowerCase()
                  .normalize("NFD")
                  .replace(/[\u0300-\u036f]/g, "")
              ) >= 0
          )
          .slice(0, 10);
      res = res.concat(
        lastSearch
          .reverse()
          .filter(
            (e) =>
              !e.label ||
              e.label.toLowerCase().indexOf(inputValue.toLowerCase()) >= 0
          )
          .slice(0, 10)
          .map((feature) => featureOption(feature))
      );
      return Promise.resolve(res.slice(0, 10));
    }

    const params = {
      q: inputValue,
      res_format: "simple",
      mode: mode,
    };
    if (oid) params["oid"] = oid;
    else if (mapId) params["map"] = mapId;

    return Axios.get("/features/search", {
      params: params,
      headers: {
        "Cache-Control": "no-cache",
        Pragma: "no-cache",
        Expires: "0",
      },
    })
      .then(({ data }) => {
        let res = [];
        if (mode === "stakes-only")
          res = layersOptions
            .filter((l) => l.searchable.indexOf(inputValue.toLowerCase()) >= 0)
            .slice(0, 10);
        res = res.concat(data.map((feature) => featureOption(feature)));
        return res;
      })
      .catch((err) => {
        console.error(err);
      });
  };

  const select = (selected) => {
    if (selected?.feature) {
      setValue(selected.feature.layerId + "/" + selected.feature.id);
      return Axios.get(
        `/layers/${selected.feature.layerId}/features/${selected.feature.id}.json`,
        {
          headers: {
            "Cache-Control": "no-cache",
            Pragma: "no-cache",
            Expires: "0",
          },
        }
      ).then(({ data }) => {
        setSelected(data);
        if (onSelect) onSelect(data);
      });
    } else {
      setSelected(selected);
      if (onSelect) onSelect(selected);
    }
  };

  const debouncedSearch = useCallback(
    debounce((inputValue, callback) => {
      // setValue(inputValue);
      searchFeatures(inputValue).then((options) => callback(options));
    }, 250),
    []
  );

  const handleFocus = async () => {
    const preFetchedOptions = await searchFeatures("");
    setPrefetchedOptions(preFetchedOptions);
  };

  return (
    <div className="search-bar">
      <AsyncSelect
        name="q"
        onChange={select}
        isMulti={false}
        placeholder={
          <span>
            <i className="fas fa-search" style={{ marginLeft: "0px" }}></i>
            &nbsp;{showPlaceholder ? "Recherche" : ""}
          </span>
        }
        noOptionsMessage={({ inputValue }) =>
          !inputValue
            ? "Commencer à taper pour rechercher"
            : inputValue.length > 3
            ? "Aucune entrée correspondante"
            : "Chargement ..."
        }
        loadingMessage={() => "Chargement ..."}
        styles={customStyles}
        cacheOptions
        loadOptions={debouncedSearch}
        defaultOptions={prefetchedOptions}
        components={{ DropdownIndicator: () => null }}
        value={value}
        key={`searchbar` + value}
        onFocus={handleFocus}
      />
    </div>
  );
};

export { SearchBar };
