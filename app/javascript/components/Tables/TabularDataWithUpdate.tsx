import { AgGridReact } from "ag-grid-react";
import { AG_GRID_LOCALE_FR } from "@ag-grid-community/locale";
import axios from "axios";
import React from "react";
import { useEffect, useState } from "react";
import {
  DeleteButton,
  applyCustomPagination,
  LastUpdateRenderer,
} from "../Tables";
import { Toast } from "../Toast";
import useCurrentUser from "../Users/CurrentUser";
import { CustomTooltip } from "../Tables/CustomTooltip";
import KeyrosModal from "../Modal";
import { BatchImporter } from "./BatchImporter";

const defaultColDef = {
  flex: 1,
  filter: true,
  floatingFilter: false,
};

const TabularDataWithUpdate = ({
  collectionEndpoint,
  columns,
  title,
  entityName,
  entityLabel,
  csvMappings,
  createForm,
}) => {
  const [collection, setCollection] = useState<[{}]>([{}]);
  const [showCreate, setShowCreate] = useState(false);
  const [showImport, setShowImport] = useState(false);
  const [loading, setLoading] = useState(true);
  const [noRowMessage, setNoRowMessage] = useState("Pas d'entrée à afficher");

  const [searchFilter, setSearchFilter] = useState("");
  const [updateFilter, setUpdateFilter] = useState<string | undefined>(
    undefined
  );
  const [filtered, setFiltered] = useState<[{}]>([{}]);
  const [updateSummary, setUpdateSummary] = useState({
    alerts: [],
    warnings: [],
  });
  const [toolsColumns, setToolsColumns] = useState([]);

  useEffect(() => {
    const summary = {
      alerts: collection.filter((d) => {
        const daySinceUpdate =
          (new Date().getTime() - new Date(d.updatedAt).getTime()) /
          (1000 * 3600 * 24);
        return daySinceUpdate > 730;
      }),
      warnings: collection.filter((d) => {
        const daySinceUpdate =
          (new Date().getTime() - new Date(d.updatedAt).getTime()) /
          (1000 * 3600 * 24);
        return daySinceUpdate > 365 && daySinceUpdate <= 730;
      }),
    };
    setUpdateSummary(summary);

    const q = searchFilter
      .toLowerCase()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "");
    if (!q) {
      setFiltered(collection);
    }
    setFiltered(
      (updateFilter ? summary[updateFilter] : collection).filter((a) =>
        Object.values(a).some(
          (v) =>
            JSON.stringify(v)
              .toLowerCase()
              .normalize("NFD")
              .replace(/[\u0300-\u036f]/g, "")
              .indexOf(q) >= 0
        )
      )
    );
  }, [collection, searchFilter, updateFilter]);

  const applyTimeFilter = (filter) => {
    if (updateFilter !== filter) setSearchFilter("");
    setUpdateFilter(updateFilter === filter ? undefined : filter);
  };

  const organisationId = location.search.substring(5);
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;

  const loadCollection = () => {
    axios
      .get<[]>(
        `/${collectionEndpoint}.json` +
          (organisationId ? "?oid=" + organisationId : "")
      )
      .then(({ data }) => {
        setCollection(data);
        setFiltered(data);
        setLoading(false);
      })
      .catch(() => {
        setNoRowMessage(
          "Erreur de chargement des données, veullez rafraichir la page"
        );
      });
  };

  useEffect(() => {
    loadCollection();
  }, []);

  const onCreate = (newObject) => {
    setCollection([newObject, ...collection]);
    setShowCreate(false);
  };

  const onImport = () => {
    loadCollection();
    setShowImport(false);
  };

  const updateRow = ({ data }) => {
    collection[collection.findIndex((a) => a.id === data.id)] = data;
    setCollection([...collection]);
    Toast.success({ title: "Enregistré" });
  };

  const save = (cell) => {
    const body = {};
    if (cell.column.colId == "location") {
      body["location_id"] = cell.newValue.id;
      body["location_type"] = cell.newValue.type;
    } else body[cell.column.colId] = cell.newValue;

    axios
      .patch(`/${collectionEndpoint}/${cell.data.id}.json`, body)
      .then(updateRow)
      .catch((res) => {
        const errors = res.response.data;
        Toast.error({
          title:
            res.response.status === 422
              ? "Données invalides"
              : res.response.statusText,
          html: Object.keys(errors)
            .map((k) => `<li><b>${k}</b> : ${errors[k][0]}</li>`)
            .join(""),
        });
      });
  };
  useEffect(() => {
    const cols = [
      {
        field: "updatedAt",
        editable: false,
        headerName: "Dernière mise à jour",
        minWidth: 110,
        cellRenderer: LastUpdateRenderer(collectionEndpoint, (response) =>
          updateRow(response)
        ),
      },
    ];
    if (isAdmin)
      cols.push({
        headerName: "",
        cellRenderer: DeleteButton(
          collectionEndpoint,
          (data) => `Supprimer ${entityLabel(data)}`,
          `Êtes vous sûr de vouloir supprimer ce ${entityName.one} ?`,
          (id) => {
            collection.splice(
              collection.findIndex((c) => c.id === id),
              1
            );
            setCollection([...collection]);
          }
        ),
        minWidth: 30,
        maxWidth: 30,
        sortable: false,
        filter: false,
        lockPosition: "right",
        cellClass: "locked-col",
      });
    setToolsColumns(cols);
  }, [currentUser, collection]);

  columns.forEach((c) => {
    if (c.headerName) c.headerTooltip = c.headerName;
  });

  const updateAlertMsg = (count, delayBack) => {
    if (count === 1)
      return `1 ${entityName.one} n'a pas été vérifié depuis ${delayBack}`;
    else
      return `${count} ${entityName.many} n'ont pas été vérifiés depuis ${delayBack}`;
  };

  return (
    <div className="card" style={{ height: "100%" }}>
      <div className="card-header">
        <h2>{title}</h2>
        <div
          style={{ position: "absolute", top: 8, left: 0, gap: 10 }}
          className="container-fluid d-flex justify-content-end"
        >
          <div className="col-xl-2 col-md-3 col-sm-4 col-xs-12 offset-md-3 offset-xl-6 position-relative">
            <input
              className=" form-control "
              id="plans-filter"
              type="text"
              placeholder="Filtrer..."
              value={searchFilter}
              onChange={(e) => setSearchFilter(e.target.value)}
              onKeyUp={(e) => setSearchFilter(e.target.value)}
            />
            {searchFilter && (
              <a
                className="clear-btn"
                role="button"
                id="plans-filter-clear"
                onClick={() => setSearchFilter("")}
              >
                <i className="fas fa-times-circle"></i>
              </a>
            )}
          </div>
          {isAdmin && (
            <>
              {csvMappings && (
                <>
                  <button
                    className="btn btn-dark"
                    onClick={() => setShowImport(true)}
                  >
                    <i className="fas fa-file"></i>
                    <span className="d-none d-md-inline">
                      {" "}
                      Importer un fichier
                    </span>
                  </button>
                  <KeyrosModal
                    show={showImport}
                    title="Importer un fichier CSV"
                    onHide={() => setShowImport(false)}
                    children={
                      <BatchImporter
                        endpoint={collectionEndpoint}
                        entityName={entityName}
                        afterCreate={onImport}
                        mappings={csvMappings}
                      ></BatchImporter>
                    }
                  ></KeyrosModal>
                </>
              )}
              <button
                className="btn btn-dark"
                onClick={() => setShowCreate(true)}
              >
                <i className="fas fa-plus"></i>
                <span className="d-none d-md-inline">
                  {" "}
                  Ajouter un {entityName.one}
                </span>
              </button>
              <KeyrosModal
                show={showCreate}
                title={`${entityName.new ?? "Nouveau"} ${entityName.one}`}
                onHide={() => setShowCreate(false)}
                children={React.cloneElement(createForm, {
                  afterCreate: onCreate,
                })}
              ></KeyrosModal>
            </>
          )}
        </div>
      </div>
      <div
        className="card-body"
        style={{ display: "flex", flexDirection: "column" }}
      >
        <div className="row" style={{ fontSize: "larger" }}>
          {updateSummary.alerts.length > 0 && (
            <div className="col-md" onClick={() => applyTimeFilter("alerts")}>
              <div
                style={{
                  cursor: "pointer",
                  outline: updateFilter === "alerts" ? "2px solid" : "",
                }}
                className="alert alert-inpage alert-danger"
              >
                <i className="fas fa-exclamation-triangle pe-2"></i>
                {updateAlertMsg(updateSummary.alerts.length, "2 ans")}
              </div>
            </div>
          )}
          {updateSummary.warnings.length > 0 && (
            <div className="col-md" onClick={() => applyTimeFilter("warnings")}>
              <div
                style={{
                  cursor: "pointer",
                  outline: updateFilter === "warnings" ? "2px solid" : "",
                }}
                className="alert alert-inpage alert-warning"
              >
                <i className="fas fa-clock pe-2"></i>
                {updateAlertMsg(updateSummary.warnings.length, "1 an")}
              </div>
            </div>
          )}
        </div>
        <div
          className="ag-theme-quartz" // applying the Data Grid theme
          style={{ height: "100%" }} // the Data Grid will fill the size of the parent container
        >
          <AgGridReact
            localeText={AG_GRID_LOCALE_FR}
            loading={loading}
            overlayLoadingTemplate={
              '<span class="ag-overlay-loading-center"><span id="js-overlay-text">Chargement en cours...</span></span>'
            }
            overlayNoRowsTemplate={noRowMessage}
            onCellValueChanged={save}
            columnDefs={columns.concat(toolsColumns)}
            onPaginationChanged={applyCustomPagination}
            rowData={filtered}
            defaultColDef={defaultColDef}
            rowSelection="multiple"
            pagination={true}
            paginationPageSize={50}
            paginationPageSizeSelector={[25, 50, 100]}
            tooltipShowDelay={1000}
            tooltipHideDelay={10000}
            tooltipComponent={CustomTooltip}
          />
        </div>
      </div>
    </div>
  );
};

export default TabularDataWithUpdate;
