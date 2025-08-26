import React, { useEffect, useRef, useState } from "react";
import AsyncSelect from "react-select/async";
import { components } from "react-select";
import { useField } from "formik";
import axios from "axios";
import FileInput from "./FileInput";
import { organisationAugmentedUrl } from "../../utils";

interface SelectedDocument {
  value: number | string;
  label: string;
}

const uploadOption: SelectedDocument = {
  value: "__UPLOAD__",
  label: "Ajouter document",
};

const DocumentSearch = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;

  const fileInputRef = useRef<any>(null);
  const [options, setOptions] = useState<SelectedDocument[]>([uploadOption]);
  const [selectedOption, setSelectedOption] = useState<SelectedDocument | null>(
    null
  );

  useEffect(() => {
    if (value && value !== "__UPLOAD__") {
      axios
        .get(`/media_center/${value}.json`)
        .then(({ data }) => {
          const loadedOption = { value: data.id, label: data.name };
          setSelectedOption(loadedOption);

          setOptions((prev) => {
            if (prev.find((o) => o.value === loadedOption.value)) return prev;
            return [
              uploadOption,
              loadedOption,
              ...prev.filter((o) => o.value !== uploadOption.value),
            ];
          });
        })
        .catch(() => {
          setSelectedOption(null);
        });
    } else {
      setSelectedOption(null);
    }
  }, [value]);

  const loadOptions = async (inputValue: string) => {
    const filteredLocal = options.filter((opt) =>
      opt.label.toLowerCase().includes(inputValue.toLowerCase())
    );

    let remoteResults: SelectedDocument[] = [];
    if (inputValue.length >= 1) {
      try {
        const { data } = await axios.get(
          organisationAugmentedUrl(
            `/media_center/search.json?q=${encodeURIComponent(inputValue)}`
          )
        );
        remoteResults = data.map((doc: any) => ({
          value: doc.id,
          label: doc.name,
        }));
      } catch {}
    }

    const merged = [uploadOption, ...filteredLocal, ...remoteResults];
    const unique = Array.from(
      new Map(merged.map((o) => [o.value, o])).values()
    );

    setOptions(unique);
    return unique;
  };

  const handleChange = (option: SelectedDocument | null) => {
    if (!option) {
      setSelectedOption(null);
      setValue(null);
      return;
    }

    if (option.value === "__UPLOAD__") {
      fileInputRef.current?.click();
      return;
    }

    setSelectedOption(option);
    setValue(option.value);
  };

  const CustomOption = (props: any) => {
    if (props.data.value === "__UPLOAD__") {
      return (
        <div
          onMouseDown={(e) => {
            e.preventDefault();
            fileInputRef.current?.click();
          }}
          style={{ padding: 10, cursor: "pointer" }}
        >
          <i className="fas fa-upload me-2" />
          Ajouter document
        </div>
      );
    }
    return <components.Option {...props} />;
  };

  return (
    <>
      <AsyncSelect
        cacheOptions
        defaultOptions={options}
        loadOptions={loadOptions}
        components={{ Option: CustomOption }}
        isClearable
        value={selectedOption}
        onChange={handleChange}
        placeholder="Ajouter ou rechercher un document..."
        noOptionsMessage={({ inputValue }) =>
          inputValue.length
            ? "Aucun document trouvé"
            : "Commencez à taper pour rechercher"
        }
        loadingMessage={() => "Chargement..."}
        styles={{
          menu: (provided) => ({
            ...provided,
            position: "sticky",
            zIndex: 9999,
          }),
        }}
      />

      <FileInput
        ref={fileInputRef}
        afterUpload={({ id, name }) => {
          const newOption = { value: id, label: name };
          setOptions((prev) => {
            if (prev.find((o) => o.value === id)) return prev;
            return [
              uploadOption,
              newOption,
              ...prev.filter((o) => o.value !== uploadOption.value),
            ];
          });
          setSelectedOption(newOption);
          setValue(id);
        }}
      />
    </>
  );
};

export default DocumentSearch;
