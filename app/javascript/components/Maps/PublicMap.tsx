import React, { useEffect, useRef, useState } from "react";
import { useForm } from "react-hook-form";
import axios from "axios";
import { Toast } from "../Toast";

import MaplibreGl from "maplibre-gl";
import "maplibre-gl/dist/maplibre-gl.css";
import { mapBoxizeKeys } from "../Utils";
import { MapImageHandler } from "../Map/MapImageHandler";
import { Overlay, OverlayTrigger, Tooltip } from "react-bootstrap";
import { isNextDayAlready } from "../FeatureInfo/CheckListForm";

const DEFAULT_LATITUDE = 46.6033;
const DEFAULT_LONGITUDE = 1.8883;
const DEFAULT_ZOOM = 7;

// Map avec les champs layers_attributes et users_attributes
interface FormMap {
  id: number;
  name: string;
  longitude: number;
  latitude: number;
  defaultZoom: number;
  background: Layer;
  layers: Layer[];
  sources: { [name: string]: Source };
}

interface Layer {
  id: number;
  name: string;
  source: string;
  layerType: string;
}

interface Source {
  type: string;
  tileSize: number | undefined;
  tiles: string[];
  url: string | undefined;
}

const PublicMap = ({ mapId, uuid }) => {
  const csrfToken = document.querySelector<any>("[name=csrf-token]").content;
  axios.defaults.headers.common["X-CSRF-TOKEN"] = csrfToken;
  axios.defaults.headers.common["Key-Inflection"] = "camel";

  const [map, setMap] = useState<FormMap>({} as FormMap);
  const [errors, setErrors] = useState<any>({});

  const {
    register,
    control,
    handleSubmit,
    watch,
    formState: { errors: formErrors },
    setValue,
  } = useForm({ defaultValues: {} as FormMap });

  const [background, setBackground] = useState(0);
  const [layers, setLayers] = useState<Layer[]>([]);
  const [width, setWidth] = useState(600);
  const [height, setHeight] = useState(400);
  const [publicUuid, setPublicUuid] = useState<string>();
  const [enabled, setEnabled] = useState<boolean>(true);
  const [lat, setLat] = useState<number>(DEFAULT_LATITUDE);
  const [lon, setLon] = useState<number>(DEFAULT_LONGITUDE);
  const [zoom, setZoom] = useState<number>(DEFAULT_ZOOM);
  const [mapElem, setMapElem] = useState();

  const changeBackground = (layer) => {
    setBackground(layer.id);
  };

  useEffect(() => {
    if (mapId) {
      axios.get<FormMap>(`/maps/${mapId}.json`).then(({ data }) => {
        mapBoxizeKeys(data.sources);
        for (let l of data.layers) {
          mapBoxizeKeys(l);
          for (let k in l) mapBoxizeKeys(l[k]);
        }
        addSymbolStyle(data);
        const bgs = data.layers.filter(
          (layer) => layer["layer-type"] === "background"
        );
        bgs.forEach((bg) => {
          bg.layout.visibility = "visible";
        });

        setBackground(bgs[0].id);
        setLat(data.latitude);
        setLon(data.longitude);
        setZoom(data.defaultZoom);
        setLayers(
          data.layers.filter((layer) => layer["layer-type"] === "stake")
        );
        setMap(data);
      });
    }
  }, [mapId]);

  useEffect(() => {
    if (!map.id) return;
    initMap();
    if (uuid)
      axios.get(`/maps/${mapId}/public/${uuid}.json`).then(({ data }) => {
        setPublicUuid(data.uuid);
        setEnabled(data.enabled);
        setBackground(data.background);
        setWidth(data.width);
        setHeight(data.height);
        setLat(data.lat);
        setLon(data.lon);
        setZoom(data.zoom);
        setLayers(
          map.layers.filter((layer) => data.layers.indexOf(layer.source) >= 0)
        );
      });
  }, [map]);

  useEffect(() => {
    if (!mapElem) return;
    mapElem.setStyle(buildStyle());
  }, [background, layers]);

  useEffect(() => {
    if (!mapElem || !zoom) return;
    mapElem.setZoom(zoom);
  }, [zoom]);

  useEffect(() => {
    if (!mapElem || !(lat && lon)) return;
    mapElem.setCenter([lon, lat]);
  }, [lat, lon]);

  const addSymbolStyle = (style) => {
    for (let l of style.layers) {
      if (l["type"] == "symbol") {
        if (l.paint["icon-image"]) {
          l.layout["icon-image"] = l.paint["icon-image"];
          delete l.paint["icon-image"];
        } else {
          l.layout["icon-image"] =
            l.icon + (l.paint["icon-style"] ? "?" + l.paint["icon-style"] : "");
          delete l.paint["icon-style"];
        }
        if (l.paint["icon-size"]) {
          l.layout["icon-size"] = l.paint["icon-size"];
          delete l.paint["icon-size"];
        }
        l.layout["icon-overlap"] = "always";
        l.layout["text-allow-overlap"] = true;
        l.layout["text-field"] = "{label}";
        l.layout["text-font"] = ["Open Sans Regular"];
        l.layout["text-size"] = 12;
        l.layout["text-offset"] = [0, 1.5];
        l.layout["text-anchor"] = "top";

        l.paint["text-color"] = "white";
        l.paint["text-halo-color"] = "black";
        l.paint["text-halo-width"] = 1;
      }
    }
  };

  const buildStyle = () => {
    const bg = map.layers.find((l) => l.id === background);
    const lays = [bg];
    const sources = {};
    if (bg) sources[bg.source] = map.sources[bg.source];

    for (const l of layers) {
      lays.push(l);
      sources[l.source] = map.sources[l.source];
    }

    return {
      version: map.version,
      glyphs: map.glyphs,
      layers: lays,
      sources: sources,
    };
  };

  const initMap = () => {
    const style = buildStyle();
    if (!mapElem) {
      let newMap = new MaplibreGl.Map({
        attributionControl: false,
        logoPosition: "bottom-left",
        container: document.getElementById("public-map"),
        style: style,
        zoom: zoom,
        center: [lon, lat],
      });
      newMap.setMinZoom(6);

      newMap.addControl(
        new MaplibreGl.AttributionControl({
          compact: true,
        })
      );

      newMap.on("moveend", () => {
        const center = newMap.getCenter();
        setLon(Math.round(center.lng * 1000) / 1000);
        setLat(Math.round(center.lat * 1000) / 1000);
        setZoom(Math.round(newMap.getZoom() * 10) / 10);
      });

      const nav = new MaplibreGl.NavigationControl();
      newMap.addControl(nav, "bottom-left");

      newMap.on("styleimagemissing", (e) => {
        MapImageHandler(e, newMap);
      });

      newMap.on("click", (e) => {
        const pointProj = e.point;
        const margin = 5;
        const bbox = [
          { x: pointProj.x - margin, y: pointProj.y + margin },
          { x: pointProj.x + margin, y: pointProj.y - margin },
        ];
        const features = newMap.queryRenderedFeatures(bbox, {
          layers: layers.map((l) => l.id),
        });
        if (!features || !features[0]) return;
        const coordinates = features[0].geometry?.coordinates.slice();

        const props = features[0].properties;
        const opening = (opened) => {
          if (opened)
            return '<span class="badge badge-pill opened">Ouvert</span>';
          return '<span class="badge badge-pill closed">Fermé</span>';
        };

        const weatherDiv = (weather) => {
          if (weather)
            return `<div class="weather" id="weather-1">
                    <img src="${weather["weather"]}">
                    <span class="text">
                      <i class="temperature line">${weather["temperature"]}°</i>
                      <i class="rain line"><i class="fas fa-egg"></i>&nbsp;${
                        weather["rain"] ? weather["rain"] + "mm" : "-"
                      }</i>
                    </span>
                  </div>`;
        };
        let weather = [];
        axios
          .get(
            `/layers/${features[0].layer.id}/features/${features[0].id}/weather`
          )
          .then((res) => {
            weather = res.data;
          })
          .finally(() => {
            const timesteps = isNextDayAlready()
              ? {
                  d0: "Demain matin",
                  d05: "Demain après-midi",
                  d1: "Après-demain",
                  d2: new Date(
                    new Date().getTime() + 3 * 24 * 3600 * 1000
                  ).toLocaleDateString(),
                }
              : {
                  d0: "Ce matin",
                  d05: "Cet après-midi",
                  d1: "Demain",
                  d2: "Après-demain",
                };

            const description = `
            <div class="feature-details feature-details-small">
              <h4>${props["label"]}</h4>
              <div class="feature-img">
                <img src="${props["img"]}" />
              </div>
              <table class="table table-features">
                <tbody>
                ${Object.keys(timesteps)
                  .map((k) => {
                    return `
                      <tr class="has-weather">
                        <th>${timesteps[k]}</th>
                        <td>
                          ${opening(props[k])}
                          ${weatherDiv(weather[k])}
                        </td>
                      </tr>
                    `;
                  })
                  .join(" ")}
                </tbody>
              </table>
            </div>`;

            new MaplibreGl.Popup()
              .setLngLat(coordinates)
              .setHTML(description)
              .addTo(newMap);
          });
      });

      setMapElem(newMap);
    }
  };

  const save = (map) => {
    if (Object.keys(formErrors).length > 0) {
      setErrors({});
    }

    const curatedMap = {
      uuid: publicUuid,
      enabled: enabled,
      lon: lon,
      lat: lat,
      zoom: zoom,
      height: height,
      width: width,
      background: background,
      layers: layers.map((l) => l.source),
      style: buildStyle(),
    };

    const request = uuid ? axios.put : axios.post;
    const url = uuid
      ? `/maps/${mapId}/public/${uuid}.json`
      : `/maps/${mapId}/public.json`;
    request(url, curatedMap)
      .then((response) => {
        //setMap(response.data);
        Toast.success({ title: "Enregistré" });
        setTimeout(
          () =>
            (window.location.href = `/maps/${mapId}/public/${response.data}`),
          2000
        );
      })
      .catch((error) => {
        if (error.response.status === 422) {
          setErrors(error.response.data);
        } else {
          Toast.error({ title: error.response.statusText });
        }
      });
  };

  const codeToInsert = () => {
    const server = `${location.protocol}/${location.host}`;
    return `<div id="public-map" style="height:${height}px;width:${width}px"></div>
        <script type="application/javascript" src="${server}/pub/${publicUuid}.js"></script>
        <link rel="stylesheet" type="text/css" href="${server}/pub/${publicUuid}.css">
    `;
  };

  const copyDivToClipboard = () => {
    var range = document.createRange();
    range.selectNode(document.getElementById("html-code"));
    window.getSelection().removeAllRanges(); // clear current selection
    window.getSelection().addRange(range); // to select text
    document.execCommand("copy");
    window.getSelection().removeAllRanges(); // to deselect
  };

  if (mapId && !map.id) {
    return (
      <React.StrictMode>
        <div className="card">
          <div className="card-header">
            <h1>Carte publique</h1>
          </div>
          <p></p>
          <div className="card-body">
            <form onSubmit={handleSubmit(save)}>
              <div className="spinner-border" role="status">
                <span className="visually-hidden"> </span>
              </div>
            </form>
          </div>
        </div>
      </React.StrictMode>
    );
  }

  return (
    <React.StrictMode>
      <div className="card">
        <div className="card-header">
          <h1>Carte publique</h1>
        </div>
        <p></p>

        <div className="card-body public-map">
          <div id="public-map" style={{ width: width, height: height }}></div>

          <form onSubmit={handleSubmit(save)}>
            <div className="form-group row">
              <label
                className="col-sm-1 col-form-label offset-sm-1"
                htmlFor="name"
              >
                Largeur
              </label>
              <div className="col-sm-1">
                <input
                  type="number"
                  id="width"
                  {...register("width", { required: true })}
                  className={`form-control ${errors.latitude}`}
                  value={width}
                  onChange={(e) => {
                    setWidth(parseInt(e.currentTarget.value));
                  }}
                  required
                />
              </div>
              <label className="col-sm-1 col-form-label" htmlFor="name">
                Hauteur
              </label>
              <div className="col-sm-1">
                <input
                  type="number"
                  id="height"
                  {...register("height", { required: true })}
                  className={`form-control ${errors.latitude}`}
                  value={height}
                  onChange={(e) => {
                    setHeight(parseInt(e.currentTarget.value));
                  }}
                  required
                />
              </div>
              <label className="col-sm-1 col-form-label" htmlFor="name">
                Latitude
              </label>
              <div className="col-sm-1">
                <input
                  type="number"
                  step="0.0001"
                  id="latitude"
                  {...register("latitude", { required: true })}
                  className={`form-control ${errors.latitude}`}
                  onChange={(e) => {
                    setLat(parseFloat(e.currentTarget.value));
                  }}
                  value={lat}
                  required
                />
              </div>
              <label className="col-sm-1 col-form-label" htmlFor="name">
                Longitude
              </label>
              <div className="col-sm-1">
                <input
                  type="number"
                  step="0.0001"
                  id="longitude"
                  {...register(`longitude`, { required: true })}
                  className={`form-control ${errors.longitude}`}
                  value={lon}
                  onChange={(e) => {
                    setLon(parseFloat(e.currentTarget.value));
                  }}
                  required
                />
              </div>
              <label className="col-sm-1 col-form-label" htmlFor="name">
                Zoom
              </label>
              <div className="col-sm-1">
                <input
                  type="number"
                  step="0.1"
                  id="defaultZoom"
                  {...register(`defaultZoom`, { required: true })}
                  className={`form-control ${errors.defaultZoom}`}
                  onChange={(e) => {
                    setZoom(parseFloat(e.currentTarget.value));
                  }}
                  value={zoom}
                  required
                />
              </div>
            </div>
            <div className="form-group row">
              <label
                className="col-sm-1 col-form-label offset-sm-1"
                htmlFor="name"
              >
                Fond de carte
              </label>
              <div className="col-sm-2">
                <div className="background-layers">
                  {map?.layers
                    ?.filter((l) => l["layer-type"] === "background")
                    .map((l) => {
                      return (
                        <div
                          className={
                            "background-layer" +
                            (l.id === background ? " selected" : "")
                          }
                          title={l.name}
                          onClick={() => changeBackground(l)}
                          key={l.id}
                        >
                          <img
                            src={map.sources[l.source].tiles[0]
                              .replace("{z}", "15")
                              .replace("{x}", "16602")
                              .replace("{y}", "11253")}
                          />
                        </div>
                      );
                    })}
                </div>
              </div>
              <label className="col-sm-2 col-form-label" htmlFor="name">
                Couches cartographiques
              </label>
              <div className="col-sm-3">
                {map?.layers
                  ?.filter((layer) => layer["layer-type"] !== "background")
                  .map((layer) => (
                    <div key={layer.id}>
                      <label>
                        <input
                          type="checkbox"
                          className="form-control form-check-input inline-checkbox"
                          checked={layers.indexOf(layer) >= 0}
                          onChange={(e) => {
                            if (e.currentTarget.checked) layers.push(layer);
                            else layers.splice(layers.indexOf(layer), 1);
                            setLayers(layers.slice());
                          }}
                        ></input>
                        {layer.name}
                      </label>
                    </div>
                  ))}
              </div>

              <label
                className="col-sm-2 col-form-label"
                htmlFor="enabled"
                style={{ textAlign: "right", verticalAlign: "bottom" }}
              >
                Accessible &nbsp;
                <input
                  type="checkbox"
                  id="enabled"
                  className="form-control form-check-input inline-checkbox"
                  checked={enabled}
                  onChange={(e) => {
                    setEnabled(e.currentTarget.checked);
                  }}
                ></input>
              </label>
            </div>
            <div className="row">
              <label className="col-sm-2 col-form-label" htmlFor="name">
                Code à insérer dans la section{" "}
                <pre>&lt;body&gt;&lt;/body&gt;</pre> de la page HTML ou WebView
              </label>
              <div className="code-snippet col-sm-8">
                {!enabled && (
                  <span>
                    <i className="fas fa-warning"></i> Une carte rendue
                    inaccessible cessera immédiatement de fonctionner sur tous
                    les sites où elle a été insérée
                  </span>
                )}
                {enabled && uuid && (
                  <span>
                    <span id="html-code">{codeToInsert()}</span>
                    <OverlayTrigger
                      placement="bottom"
                      overlay={
                        <Tooltip id={"tooltip-copy"}>Copier le code</Tooltip>
                      }
                    >
                      <i
                        className="icon-btn fas fa-copy"
                        onClick={() => copyDivToClipboard()}
                      ></i>
                    </OverlayTrigger>
                  </span>
                )}
                {enabled && !uuid && (
                  <span>
                    Le code à insérée sera disponible après la première
                    sauvegarde de la carte publique
                  </span>
                )}
              </div>
              <div className="col-sm-2">
                <button type="submit" className="btn btn-success">
                  {" "}
                  Enregistrer
                </button>
              </div>
            </div>
          </form>
        </div>
      </div>
    </React.StrictMode>
  );
};

export default PublicMap;
