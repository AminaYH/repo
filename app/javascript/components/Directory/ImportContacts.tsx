import Papa from "papaparse";
import React, { useCallback } from "react";
import { useState } from "react";
import { useDropzone } from "react-dropzone";
import { Toast } from "../Toast";
import { Alert, Spinner } from "react-bootstrap";
import axios from "axios";
import { toSnakeCase } from "../Utils";
import { Header, Mapping } from "../../types/Csv";

export const ImportContacts = ({ afterCreate }) => {
  const mappings = [
    { column: "", label: "Ne pas importer", known_token: [], format: "" },
    {
      column: "title",
      label: "Fonction",
      known_token: [
        "titre",
        "fonction",
        "poste",
        "intitule de poste",
        "company_name",
      ],
      format: "",
    },
    {
      column: "firstName",
      label: "Prénom",
      known_token: ["prenom", "first_name"],
      format: "",
    },
    {
      column: "lastName",
      label: "Nom de famille",
      known_token: ["nom", "last_name"],
      format: "",
    },
    {
      column: "completeName",
      label: "Nom complet",
      known_token: ["nom complet"],
      format: "",
    },
    {
      column: "phone",
      label: "Téléphone principal",
      known_token: ["telephone", "phone"],
      format: "",
    },
    {
      column: "altPhone",
      label: "Téléphone alternatif",
      known_token: ["mobile", "cell phone", "phone1"],
      format: "",
    },
    { column: "email", label: "Email", known_token: ["email"], format: "" },
    {
      column: "stake",
      label: "Adresse ou enjeu associé",
      known_token: [
        "adresse",
        "code postal",
        "commune",
        "ville",
        "etablissement",
        "address",
        "city",
        "county",
        "state",
      ],
      format: "",
      multi: true,
    },
    { column: "tags", label: "Tags", known_token: [], format: "", multi: true },
  ] as Mapping[];

  const translate = {
    MissingQuotes: "Manque des guillemets",
    UndetectableDelimiter: "Impossible de détecter le délimiteur de colonne",
    TooFewFields: "Pas assez de colonnes",
    TooManyFields: "Trop de colonnes",
  };

  const [csvData, setCsvData] = useState([]);
  const [headers, setHeaders] = useState<{ [key: string]: Header }>({});
  const [errors, setErrors] = useState([]);
  const [loading, setLoading] = useState(false);
  const [importing, setImporting] = useState(false);
  const [filename, setFilename] = useState();

  const onDrop = useCallback((acceptedFiles) => {
    if (acceptedFiles.length) {
      const file = acceptedFiles[0]; // Only one file accepted.

      if (file.type !== "text/csv") {
        Toast.error({ title: "Le fichier doit être au format CSV" });
        return;
      }

      setFilename(file.name);

      return parseData(file);
    }
  }, []);
  const { getRootProps, getInputProps, isDragActive } = useDropzone({ onDrop });

  const parseData = (file) => {
    setLoading(true);
    Papa.parse(file, {
      header: true,
      skipEmptyLines: false,
      complete: ({ data, meta, errors }) => {
        detectHeaders(meta.fields, data);
        setErrors(errors);
        setCsvData(
          data.filter(
            (d, i) => errors.filter((err) => err.row === i).length === 0,
          ),
        ),
          setLoading(false);
      },
    });
  };

  const removeAccentsAndDowncase = (str) => {
    return str
      .trim()
      .toLowerCase()
      .normalize("NFD")
      .replace(/\p{Diacritic}/gu, "");
  };

  const detectHeaders = (headerRow, data) => {
    const headers = {};
    const samples = data.slice(0, 5);
    for (const i in headerRow) {
      const h = headerRow[i];
      headers[h] = { samples: samples.map((s) => s[h]) };
      for (const mapping of mappings)
        if (mapping["known_token"].indexOf(removeAccentsAndDowncase(h)) >= 0) {
          headers[h]["mapping"] = mapping;
          break;
        }
    }
    setHeaders(headers);
  };

  const mappingChanged = (column, mappedColumn) => {
    headers[column]["mapping"] = mappings[mappedColumn];
    setHeaders({ ...headers });
  };

  const importData = () => {
    const data = csvData.map((csvRow) => {
      const row = {};
      Object.keys(csvRow).forEach((column) => {
        if (headers[column].mapping)
          if (row[toSnakeCase(headers[column].mapping.column)])
            row[toSnakeCase(headers[column].mapping.column)] +=
              "; " + csvRow[column];
          else
            row[toSnakeCase(headers[column].mapping.column)] = csvRow[column];
      });
      return row;
    });

    setImporting(true);
    axios
      .post("/contacts/batch.json", { data: data })
      .then(({ data: { updated, created } }) => {
        Toast.success({
          title: "Import réussi",
          text: `${created} contacts crées, ${updated} contacts mis à jour`,
          timer: 5000,
        });
        if (afterCreate) afterCreate();
      })
      .catch(({ data: { error } }) => {
        Toast.error(error);
      })
      .finally(() => {
        setImporting(false);
      });
  };

  return (
    <div>
      <div className="form-group mb-3">
        <label className="required">Sélectionner le fichier à importer</label>
        <div>
          <div
            {...getRootProps({ className: "dropzone" })}
            style={{
              maxHeight: "70px",
              overflow: "hidden",
              padding: "12px 20px",
            }}
          >
            <input
              {...getInputProps({
                accept: "text/csv",
                multiple: false,
              })}
            />
            {!filename ? (
              <p>
                Déposez un tableau au format <em>CSV</em> ici ou cliquez pour le
                sélectionner
              </p>
            ) : (
              <p className="file-import">
                <i className="fas fa-file"></i> {filename}
              </p>
            )}
          </div>
        </div>
      </div>
      {loading && (
        <div className="loader">
          <Spinner animation="border"></Spinner>
          <p>Lecture du fichier en cours...</p>
        </div>
      )}
      {!loading && filename && (
        <div className="form-group mb-3">
          {csvData && (
            <Alert key="info" variant="primary" className="alert-inpage">
              {csvData.length} nouvelles entrées vont être crées
            </Alert>
          )}
          {errors?.length > 0 && (
            <Alert key="errors" variant="danger" className="alert-inpage">
              <h6>Erreurs</h6>
              <ul style={{ marginBottom: 0 }}>
                {errors.map((err: { row; code; message }) => (
                  <li key={err.row}>
                    <b>Ligne {err.row + 2}</b>: &nbsp;
                    <span>{translate[err.code]}</span>
                    &nbsp;<small>({err.message})</small>
                  </li>
                ))}
              </ul>
            </Alert>
          )}
          {headers && (
            <div>
              <table className="csv-table">
                <thead>
                  <tr className="small-header">
                    <th>Colonne du fichier</th>
                    <th>Example</th>
                    <th>Attribut à extraire</th>
                  </tr>
                </thead>
                <tbody>
                  {Object.entries(headers).map((column) => (
                    <tr key={column[0]}>
                      <th>{column[0]}</th>
                      <td>
                        <div className="samples-column">
                          {column[1].samples.join(", ")}
                        </div>
                      </td>
                      <td className="mapping-column">
                        <select
                          className="form-control"
                          value={column[1].mapping && column[1].mapping.column}
                          onChange={(e) =>
                            mappingChanged(column[0], e.currentTarget.value)
                          }
                        >
                          {mappings.map((mapping) => (
                            <option key={mapping.column} value={mapping.column}>
                              {mapping.label}
                            </option>
                          ))}
                        </select>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
              <Alert variant="secondary" className="alert-inpage">
                Veuillez vérifier l'attribution des colonnes
              </Alert>

              <div className="form-group float-end">
                {!importing && (
                  <button
                    type="button"
                    onClick={importData}
                    className="btn btn-dark btn-sm"
                  >
                    Importer les {csvData.length} contacts
                  </button>
                )}
                {importing && (
                  <button
                    type="button"
                    className="btn btn-secondary btn-sm disabled"
                  >
                    <i className="fas fa-spinner fa-spin"></i>Import en cours,
                    veuillez patienter...
                  </button>
                )}
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
};
