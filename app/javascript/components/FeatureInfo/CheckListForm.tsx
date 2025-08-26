import React, { useEffect, useState } from "react";
import KeyrosModal from "../Modal";
import axios from "axios";
import { WaterLevelChart, WaterStation } from "./WaterLevelChart";
import { CheckListDown, CheckListUp, CheckListVisual } from "./CheckList";

export interface Checklist {
  opening: boolean | false;
  pollution_check: boolean | false;
  pollution_comments: string | "";
  weather_check: boolean | false;
  flowrate_check: boolean | false;
  visual_check: boolean | false;
  visual_comments: string | "";
  public_message: string | "";
}

export const isNextDayAlready = () => {
  const now = new Date();
  return now.getHours() + now.getMinutes() / 30.0 >= 19.5;
};

const CheckListForm = ({ onClose, feature, opening, weather }) => {
  const [showCheckList, setShowCheckList] = useState(true);
  const [dayIndex, setDayIndex] = useState(0);
  const [values, setValues] = useState<[Checklist]>(
    opening.map((o) => {
      return { opening: o };
    })
  );

  useEffect(() => {
    axios
      .get(
        `/layers/` +
          feature.layerId +
          "/features/" +
          feature.id +
          "/results.json"
      )
      .then((res) => {
        const data = res.data;
        opening.forEach((o, i) => {
          data[i]["opening"] = o;
        });
        for (let i = 3; i >= 0; i--) propagateMeasures(i, res.data, true);
      });
  }, [feature]);

  const today = new Date();
  if (isNextDayAlready()) today.setDate(today.getDate() + 1);
  const tomorrow = new Date(today.getTime());
  tomorrow.setDate(tomorrow.getDate() + 1);
  const dayAfter = new Date();
  dayAfter.setDate(dayAfter.getDate() + 2);
  const openingSequence = [
    today.toLocaleDateString() + " - Matin",
    today.toLocaleDateString() + " - Après-midi",
    tomorrow.toLocaleDateString(),
    dayAfter.toLocaleDateString(),
  ];

  const nextDay = (inc) => {
    setDayIndex(Math.min(Math.max(dayIndex + inc, 0), 3));
  };

  useEffect(() => {
    if (showCheckList === false && onClose) onClose();
  }, [showCheckList]);

  const save = () => {
    feature["d0"] = values[0].opening;
    feature["d05"] = values[1].opening;
    feature["d1"] = values[2].opening;
    feature["d2"] = values[3].opening;
    axios
      .put(
        `/layers/` +
          feature.layerId +
          "/features/" +
          feature.id +
          "/results.json",
        { values: values }
      )
      .then(() => {
        onClose({ ...feature });
        setShowCheckList(false);
      });
  };

  const valueChanged = (key, value) => {
    values[dayIndex][key] = value;
    values[dayIndex]["touched"] = true;
    valuesChanged(dayIndex, false);
  };

  const valuesChanged = (i, propagate) => {
    values[i] = { ...values[i] };
    if (propagate) propagateMeasures(i, values);
    else setValues({ ...values });
  };

  const propagateMeasures = (
    from_day: number,
    values: [Checklist],
    keepExisting
  ): void => {
    for (let day = from_day + 1; day < 4; day++)
      ["lab", "ars", "coliminder"].forEach((type) => {
        Object.keys(values[from_day]).forEach((c) => {
          if (c.startsWith(type + "_")) {
            if (keepExisting && !values[day][c]) values[day]["touched"] = true;
            values[day][c] =
              (keepExisting && values[day][c]) || values[from_day][c];
          }
        });
      });
    setValues({ ...values });
  };

  const [station, setStation] = useState<WaterStation>();
  const [stations, setStations] = useState<[WaterStation]>([]);

  useEffect(() => {
    const map = window.location.href.split("#")[0].split("/").reverse()[0];
    axios.get(`/maps/` + map + "/stations.json").then((res) => {
      setStations(res.data);
      setStation(res.data[2]);
    });
  }, []);

  const stationChanged = (e) => {
    const id = parseInt(e.currentTarget.value);
    setStation(stations.find((s) => s.id === id));
  };

  return (
    <KeyrosModal
      className="checklist-modal"
      show={showCheckList}
      title={
        <>
          <h2>{feature.label}</h2>
          <h2 className="ms-4 fw-bolder date">{openingSequence[dayIndex]}</h2>
          <div className="time-controls">
            <h2>
              <i
                className={
                  "fas fa-chevron-left" + (dayIndex == 0 ? " disabled" : "")
                }
                onClick={() => nextDay(-1)}
              ></i>
              &nbsp;
              <i
                className={
                  "fas fa-chevron-right" + (dayIndex == 3 ? " disabled" : "")
                }
                onClick={() => nextDay(1)}
              ></i>
            </h2>
          </div>
        </>
      }
      children={
        <div className="checklist container px-4">
          <div className="row gx-5">
            <div className="col-lg-6">
              {[0, 1, 2, 3].map((i) => (
                <div style={{ display: i === dayIndex ? "block" : "none" }}>
                  <CheckListUp
                    dayValues={values[i]}
                    weather={weather[i]}
                    valueChanged={(propagate) => valuesChanged(i, propagate)}
                    key={i}
                  ></CheckListUp>
                </div>
              ))}
              <div className="row check">
                <div className="col-10">
                  <h3>
                    Débits
                    <select onChange={stationChanged} value={station?.id}>
                      {stations.map((s) => (
                        <option key={s.id} value={s.id}>
                          {s.label}
                        </option>
                      ))}
                    </select>
                  </h3>
                </div>
                <div className="col-2 col-checkbox">
                  <input
                    type="checkbox"
                    checked={values[dayIndex].flowrate_check}
                    onChange={(e) => {
                      valueChanged("flowrate_check", e.currentTarget.checked);
                    }}
                  />
                </div>
                <div className="col-12">
                  {station && station.id && (
                    <WaterLevelChart
                      compact
                      title={station.label}
                      layerId={station.layerId}
                      stationId={station.id}
                      defaultVariable={"flowrate"}
                    />
                  )}
                </div>
              </div>
              {[0, 1, 2, 3].map((i) => (
                <div style={{ display: i === dayIndex ? "block" : "none" }}>
                  <CheckListVisual
                    dayValues={values[i]}
                    valueChanged={(propagate) => valuesChanged(i, propagate)}
                    key={i}
                  ></CheckListVisual>
                </div>
              ))}
            </div>
            <div className="col-lg-6">
              {[0, 1, 2, 3].map((i) => (
                <div style={{ display: i === dayIndex ? "block" : "none" }}>
                  <CheckListDown
                    dayValues={values[i]}
                    valueChanged={(propagate) => valuesChanged(i, propagate)}
                    key={i}
                  ></CheckListDown>
                </div>
              ))}
            </div>
          </div>
        </div>
      }
      footer={
        <>
          <button
            type="button"
            className="save-btn dark-btn"
            onClick={() => save()}
          >
            {" "}
            Enregistrer{" "}
          </button>
          {/* <Button variant='outline-primary' onClick={() => setShowCheckList(false)}>
          Annuler
        </Button> */}
        </>
      }
      onHide={() => setShowCheckList(false)}
    />
  );
};

export default CheckListForm;
