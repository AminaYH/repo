import React, { useEffect, useState } from "react";
import { useProjectionStore } from "../../store";
import { forecastTimeIntervals, forecastTimePill } from "../legends/colorScale";
import { Toast } from "../Toast";
import axios from "axios";
import I18n from "../../packs/translations";
import { WaterLevelChart } from "../FeatureInfo/WaterLevelChart";
import { FileUploader } from "../ReactHookForms/FileUploader";
import { Impacts } from "../ProjectionStakeIntersection/Impacts";

import type { Forecast, User } from "../../types";

import type { StakeProperties, PublicNames } from "../../types";
import { isNextDayAlready } from "../FeatureInfo/CheckListForm";

const StakeInfo = ({
  stake,
  names,
  currentUser,
  onFunctionalChanged,
  onSetWeather,
}: {
  stake: StakeProperties;
  names: PublicNames | undefined;
  currentUser: User | undefined;
  onFunctionalChanged: (stake: StakeProperties) => void;
  onSetWeather: (weather: any) => void;
}) => {
  // Store
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );

  // States
  const [currentFeature, setCurrentFeature] = useState(stake);
  const [featureConfig, setFeatureConfig] = useState({});
  const [weather, setWeather] = useState({});
  const [featureImpact, setFeatureImpact] = useState(undefined);
  const [statusUpdating, setStatusUpdating] = useState(false);

  const dysfunctionsIn = currentFeature["dys_in"];

  const interval = forecastTimeIntervals({
    currentForecast: selectedProjection,
    delay: dysfunctionsIn,
  });

  const isDysfunctional = (delay) => delay === 0;

  const isAdmin = currentUser?.isAdmin || false;

  useEffect(() => {
    setCurrentFeature(stake);
    setFeatureConfig({});
    if (stake && stake._configurable) {
      const lid = stake.layerId.split("-").reverse()[0];
      axios
        .get(`/layers/${lid}/features/${stake.id}/configuration.json`)
        .then(({ data }) => setFeatureConfig(data))
        .catch(() => {
          console.warn("Error in loading feature configuration");
        });
    }
  }, [stake]);

  useEffect(() => {
    if (
      Object.entries(stake).filter(
        (name_value) =>
          excluded.indexOf(name_value[0]) == -1 &&
          typeof name_value[1] == "boolean"
      ).length === 0
    )
      return;
    if (stake)
      axios
        .get(`/layers/${stake.layerId}/features/${stake.id}/weather`)
        .then((res) => {
          setWeather(res.data);
          if (onSetWeather) onSetWeather(res.data);
        });
  }, [currentFeature]);

  useEffect(() => {
    setFeatureImpact(undefined);
    if (
      !currentFeature._configurable ||
      !selectedProjection ||
      selectedProjection?.type === "forecast"
    )
      return;
    const scenarioIds =
      selectedProjection.type === "scenario"
        ? [selectedProjection.id]
        : selectedProjection.scenarios.map((s) => s.id);

    if (stake)
      axios
        .get(
          `/layers/${currentFeature.layerId}/feature_threats/${
            currentFeature.id
          }.json?scenario_id=${scenarioIds.join("+")}`
        )
        .then((res) => {
          if (Object.keys(res.data).length) setFeatureImpact(res.data);
          else setFeatureImpact(undefined);
        })
        .catch(() => {
          setFeatureImpact(undefined);
        });
  }, [currentFeature, selectedProjection]);

  const changeFeatureStatus = (e) => {
    e.stopPropagation();

    const { layerId, id, dys_in } = currentFeature;
    const isFunctional = isDysfunctional(dys_in);
    const lid = layerId.split("-").reverse()[0];
    setStatusUpdating(true);
    const url = `/layers/${lid}/features/${id}/status`;
    axios
      .put(url, {
        forecast_bulletin_id: (selectedProjection as Forecast).id,
        is_functional: isFunctional,
      })
      .then(() => {
        Toast.success({
          title: "Mise à jour réussie",
          text: `Statut changé pour ${
            isFunctional ? "functionel" : "dysfunctionel"
          }`,
        });
        currentFeature["base_dys_in"] = currentFeature["dys_in"];
        currentFeature["dys_in"] = isFunctional ? undefined : 0;
        currentFeature["featureResultOverrideId"] = true;
        setCurrentFeature({ ...currentFeature });
        onFunctionalChanged(currentFeature);
      })
      .catch((error) => {
        console.error(error);
        Toast.error({
          title: "Impossible de mettre à jour le statut",
          text: error,
        });
      })
      .finally(() => setStatusUpdating(false));
    return false;
  };

  const removeOverride = (e) => {
    e.stopPropagation();
    const { layerId, id } = currentFeature;
    const lid = layerId.split("-").reverse()[0];
    const url = `/layers/${lid}/features/${id}/status`;
    setStatusUpdating(true);
    axios
      .delete(url, { data: { forecast_bulletin_id: selectedProjection?.id } })
      .then(() => {
        Toast.success({
          title: "Mise à jour réussie",
          text: `Statut changé pour fonctionel`,
        });
        currentFeature["dys_in"] = currentFeature["base_dys_in"];
        delete currentFeature["featureResultOverrideId"];
        delete currentFeature["base_dys_in"];
        setCurrentFeature({ ...currentFeature });
        onFunctionalChanged(currentFeature);
      })
      .catch((error) => {
        Toast.error({
          title: "Impossible de mettre à jour le statut",
          text: error,
        });
      })
      .finally(() => setStatusUpdating(false));
    return false;
  };

  const attributes = Object.entries(stake);

  const translate = (name) => {
    const translation = {
      d0: "Aujourd'hui",
      d1: "Demain",
      d2: "Après-demain",
      site_baign: "Site de baignade",
      true: "Ouvert",
      false: "Fermé",
      nature: "Catégorie",
      usage1: "Nature",
      nb_logts: "Logement(s)",
      nb_etages: "Étage(s)",
      toponyme: "Désignation",
      commune: "Commune",
      quartier: "Quartier",
      nat_detail: "Nature",
      criticality: "Échelle de criticité",
      hazard_limitation: "Hauteur d'eau maximale admise (cm)",
      affected_population: "Population",
      affected_population_attributes: "Type de population affectée",
      repair_cost: "Coût de réparation (€)",
      repair_delay: "Délai de réparation (jours)",
      organigram: "Organigrammes",
      comments: "Commentaires",
      contacts: "Contacts",
      action_plans: "Plans d'action",
      open: "Ouvrir",
      other: "Autre",
      skyscraper: "Immeuble de grande hauteur",
      group_housing: "Habitat collectif",
      individual_housing: "Habitat individuel",
      public_access: "Bâtiment recevant du public",
      industrial_agricultural: "Industriel ou agricole",
      ...names,
    };
    if (isNextDayAlready())
      Object.assign(translation, {
        d0: "Demain matin",
        d05: "Demain après-midi",
        d1: "Après-demain",
        d2: new Date(
          new Date().getTime() + 3 * 24 * 3600 * 1000
        ).toLocaleDateString(),
      });
    if (!name) return "";
    return translation[name.toString()] || name;
  };

  const excluded = [
    "id",
    "label",
    "dys_in",
    "base_dys_in",
    "featureResultOverrideId",
    "layerId",
    "layerName",
    "img",
    "hauteur",
    "largeur",
    "center",
    "bounding_box",
    "axes_routiers_features_id",
    "_configurable",
    "_info",
    "_isGeometryEditable",
  ];

  let img = attributes?.filter((name_value) => name_value[0] == "img");
  if (img.length) img = img[0][1];
  else img = false;

  return !attributes?.length ? (
    <div className="alert-inpage alert-warning">
      {I18n.t("components.feature_info.sidebar.no_attributes")}
      {isAdmin && (
        <>
          <br />
          <a
            href={`/layers/${currentFeature.layerId}/feature_public_displays`}
            target="_blank"
            rel="noopener noreferrer"
          >
            {I18n.t("components.feature_info.sidebar.setup_public_attributes")}
          </a>
        </>
      )}
    </div>
  ) : (
    <>
      <div className="feature-details">
        {img && (
          <div className="feature-img">
            <img src={img} />
            <FileUploader
              className="overlay-button"
              publicUpload={true}
              path="/images"
              afterUpload={(data) => {
                const imgUrl = data.url;
                const url = `/layers/${stake.layerId}/features/${stake.id}.json`;
                axios
                  .patch(url, { img: imgUrl })
                  .then(() => {
                    Toast.success({ title: "Mise à jour réussie" });
                    stake.img = imgUrl;
                    setCurrentFeature({ ...stake });
                    onFunctionalChanged(stake);
                  })
                  .catch((error) => {
                    console.error(error);
                    Toast.error({
                      title: "Impossible de mettre à jour le statut",
                      text: error,
                    });
                  });
              }}
            />
          </div>
        )}
        <table className="table table-features">
          <tbody>
            {currentFeature._configurable && selectedProjection?.issuedAt && (
              <tr key="forecast">
                <th>Dysfonctionne</th>
                <td>
                  {forecastTimePill(interval)}
                  {isAdmin && statusUpdating ? (
                    <span className="icon-btn pull-right mx-1">
                      <i
                        className="fas fa-spinner fa-spin"
                        title="En cours de mise à jour..."
                      ></i>
                    </span>
                  ) : currentFeature.featureResultOverrideId !== undefined ? (
                    <>
                      <i
                        className="fas fa-star align-top"
                        style={{ fontSize: "10px", color: "#FFFF49" }}
                        title="Statut surchargé"
                      ></i>
                      <span
                        onClick={removeOverride}
                        className="icon-btn pull-right mx-1"
                        title="Changer le statut"
                      >
                        <i className="fas fa-ban"></i>
                      </span>
                    </>
                  ) : (
                    <span
                      className="icon-btn pull-right mx-1"
                      onClick={changeFeatureStatus}
                    >
                      {isDysfunctional(currentFeature.dys_in) ? (
                        <i
                          className="fas fa-check text-success"
                          title="Marquer comme fonctionnel"
                        ></i>
                      ) : (
                        <i
                          className="fas fa-times text-danger"
                          title="Marquer comme dysfonctionnel"
                        ></i>
                      )}
                    </span>
                  )}
                </td>
              </tr>
            )}
            {featureImpact && (
              <tr key="impact">
                <td colSpan={2}>
                  <b>
                    <i>{selectedProjection?.name}</i>
                  </b>
                  <Impacts
                    impact={featureImpact.impact}
                    placement="left"
                  ></Impacts>
                </td>
              </tr>
            )}
            {weather &&
              attributes
                .filter((name_value) => excluded.indexOf(name_value[0]) == -1)
                .map((name_value, index) => {
                  let val = "<span>" + translate(name_value[1]) + "</span>";
                  let has_weather = false;
                  if (
                    [
                      "commercial_status",
                      "pcs_status",
                      "dicrim_status",
                    ].indexOf(name_value[0]) >= 0
                  ) {
                    return (
                      <tr
                        key={`${name_value[0]}`}
                        className={has_weather ? "has-weather" : ""}
                      >
                        <th>
                          {translate(name_value[0])}
                          <FileUploader path="/documents"></FileUploader>
                        </th>
                        <td>
                          <select
                            value={name_value[1]}
                            onChange={(e) => {
                              const newValue = e.currentTarget.value;
                              axios
                                .put(
                                  `/layers/${stake.layerId}/features/${stake.id}/feature_status.json`,
                                  {
                                    values: {
                                      field: name_value[0],
                                      status: newValue,
                                    },
                                  }
                                )
                                .then(() => {
                                  name_value[1] = newValue;
                                  setCurrentFeature({ ...currentFeature });
                                  Toast.success("Status mis à jour");
                                })
                                .catch(() => {
                                  Toast.error({
                                    title: "Erreur",
                                    body: "Impossible de mettre le status à jour",
                                  });
                                })
                                .finally(() => {
                                  onFunctionalChanged(stake);
                                });
                            }}
                          >
                            {name_value[0] == "commercial_status" ? (
                              <>
                                <option>Indéfini</option>
                                <option>À contacter</option>
                                <option>En cours</option>
                                <option>Acquis Keyros</option>
                                <option>Numérisk</option>
                                <option>Groupama/Predict</option>
                                <option>Perdu</option>
                                <option>Autre</option>
                              </>
                            ) : (
                              <>
                                <option>À collecter</option>
                                <option>Collecté</option>
                                <option>En cours d&apos;analyse</option>
                                <option>Analyé</option>
                                <option>Inexistant</option>
                              </>
                            )}
                          </select>
                        </td>
                      </tr>
                    );
                  } else if (typeof name_value[1] == "boolean") {
                    const w = weather[name_value[0]];
                    let met = "";
                    if (w) {
                      met =
                        '<div class="weather" id="weather-' +
                        (index - 1) +
                        '"><img src="' +
                        w.weather +
                        '"/><span class="text"><i class="temperature line">' +
                        w.temperature +
                        '°</i><i class="rain line"><i class="fas fa-egg"></i>&nbsp' +
                        (w.rain ? w.rain + "mm" : "-") +
                        "</i></span></div>";
                      has_weather = true;
                    }
                    if (name_value[1])
                      val =
                        '<span class="badge badge-pill" style="color: black; background-color: rgb(0,200,0);width:62px;">Ouvert</span>' +
                        met;
                    else
                      val =
                        '<span class="badge badge-pill" style="color: black; background-color: rgb(255,100,100);width:62px;">Fermé</span>' +
                        met;
                  } else typeof name_value[1] == "object";
                  {
                    if (name_value[0] == "priorite_n" || name_value[0] == "ied")
                      if (name_value[1] == "1") val = "<span>Oui</span>";
                      else val = "<span>Non</span>";
                    if (
                      name_value[1] &&
                      name_value[1].toString().startsWith("http")
                    )
                      val =
                        "<a href='" +
                        name_value[1] +
                        "' target='_blank'>" +
                        translate("open") +
                        "</a>";
                    if (name_value[1] === 9999999)
                      val = "<span>Non applicable</span>";

                    return (
                      <tr key={`${name_value[0]}`}>
                        <th>{translate(name_value[0])}</th>
                        <td dangerouslySetInnerHTML={{ __html: val }}></td>
                      </tr>
                    );
                  }
                })}
            {Object.entries(featureConfig)
              .filter((name_value) => excluded.indexOf(name_value[0]) == -1)
              .filter((name_value) => name_value[1])
              .map((name_value) => {
                let val = "<span>" + translate(name_value[1]) + "</span>";
                if (name_value[1].toString().startsWith("http"))
                  val =
                    "<a href='" +
                    name_value[1] +
                    "' target='_blank'>" +
                    translate("open") +
                    "</a>";
                if (name_value[1] === 9999999)
                  val = "<span>Non applicable</span>";
                if (parseInt(name_value[1]) < 0)
                  val =
                    Math.abs(parseInt(name_value[1])) + " (&#42;estimation)";
                return (
                  <tr key={`${name_value[0]}`}>
                    <th>{translate(name_value[0])}</th>
                    <td dangerouslySetInnerHTML={{ __html: val }}></td>
                  </tr>
                );
              })}
            {stake && stake.cdstationh && (
              <tr>
                <td colSpan={2}>
                  <WaterLevelChart
                    title={stake.lbstationh}
                    layerId={stake.layerId}
                    stationId={stake.id}
                  />
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </>
  );
};

export default StakeInfo;
