import React from "react";

export const CheckListUp = ({ dayValues, weather, valueChanged }) => {
  const valuesChanged = (key, value) => {
    dayValues[key] = value;
    dayValues["touched"] = true;
    valueChanged(true);
  };

  return (
    dayValues && (
      <>
        <div className="row" style={{ minHeight: 105 }}>
          <div className="col" style={{ flex: 9 }}>
            <h2 style={{ fontSize: 28 }}>Ouverture</h2>
          </div>
          <div className="col open-switcher">
            {dayValues && (
              <label className="switch switch-success switch-3d">
                <input
                  type="checkbox"
                  className="switch-input form-control form-check-input"
                  checked={dayValues.opening}
                  onChange={(e) => {
                    valuesChanged("opening", e.currentTarget.checked);
                  }}
                ></input>
                <span
                  data-on="Oui"
                  data-off="Non"
                  className={
                    "switch-label" + (dayValues.opening ? " checked" : "")
                  }
                ></span>
                <span
                  className={
                    "switch-handle" + (dayValues.opening ? " checked" : "")
                  }
                ></span>
              </label>
            )}
            {dayValues.opening ? (
              <span
                className="badge badge-pill"
                style={{ backgroundColor: "rgb(0,200,0)" }}
              >
                Ouvert
              </span>
            ) : (
              <span
                className="badge badge-pill"
                style={{ backgroundColor: "rgb(255,100,100)" }}
              >
                Fermé
              </span>
            )}
          </div>

          <div
            className={`col-12 mt-2 public-message ${
              dayValues.opening ? "disabled" : ""
            }`}
          >
            <div className="form-group row">
              <label
                className="col-sm-3 col-form-label"
                htmlFor="public_message"
              >
                Message au public:
              </label>
              <div className="col-sm-9">
                <textarea
                  id="measures"
                  className="form-control"
                  value={!dayValues.opening ? dayValues.public_message : ""}
                  onChange={(e) => {
                    valuesChanged("public_message", e.currentTarget.value);
                  }}
                />
              </div>
            </div>
          </div>
        </div>
        <div className="row check">
          <div className="col-9">
            <h3>Météo</h3>
          </div>
          <div className="col-3 col-checkbox">
            <input
              type="checkbox"
              checked={dayValues.weather_check}
              onChange={(e) => {
                valuesChanged("weather_check", e.currentTarget.checked);
              }}
            />
          </div>
          <div className="col-12">
            {weather && (
              <div className="row">
                <div className="col-sm-4 col-form-label">
                  Prévisions MétéoFrance:
                </div>
                <div className="col-8">
                  <div
                    className="weather weather-box"
                    id={`weather`}
                    key={`weather`}
                  >
                    <img src={weather.weather} />
                    <span className="text">
                      <i className="temperature line">{weather.temperature}°</i>
                      <i className="rain line">
                        <i className="fas fa-egg"></i>&nbsp;
                        {weather.rain ? weather.rain + "mm" : "-"}
                      </i>
                    </span>
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>
      </>
    )
  );
};

export const CheckListDown = ({ dayValues, valueChanged }) => {
  const valuesChanged = (key, value) => {
    dayValues[key] = value;
    dayValues["touched"] = true;
    valueChanged(true);
  };

  const resetMeasures = (type: string): void => {
    Object.keys(dayValues).forEach((c) => {
      if (c.startsWith(type + "_")) dayValues[c] = undefined;
    });
    valueChanged(false);
  };

  return (
    dayValues && (
      <>
        <div className="row check">
          <div className="col-9">
            <h3>Pollution</h3>
          </div>
          <div className="col-3 col-checkbox">
            <input
              type="checkbox"
              checked={dayValues.pollution_check}
              onChange={(e) => {
                valuesChanged("pollution_check", e.currentTarget.checked);
              }}
            />
          </div>
        </div>

        <div className="row">
          <div className="col">
            <b>Mesures labo:</b>
          </div>
          <div className="col">
            <button
              className="btn-dark btn-small float-end"
              onClick={() => resetMeasures("lab")}
            >
              Nouvelles mesures
            </button>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Date:
          </label>
          <div className="col-9">
            <input
              type="date"
              className="form-control"
              defaultValue={dayValues.lab_date}
              onChange={(e) => {
                valuesChanged("lab_date", e.currentTarget.value);
              }}
            />
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            E.Coli:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.lab_ecoli}
                onChange={(e) => {
                  valuesChanged("lab_ecoli", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Entérocoques:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.lab_entero}
                onChange={(e) => {
                  valuesChanged("lab_entero", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>

        <div className="row mt-3">
          <div className="col">
            <b>Mesures ARS:</b>
          </div>
          <div className="col">
            <button
              className="btn-dark btn-small float-end"
              onClick={() => resetMeasures("ars")}
            >
              Nouvelles mesures
            </button>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Date:
          </label>
          <div className="col-9">
            <input
              type="date"
              className="form-control"
              defaultValue={dayValues.ars_date}
              onChange={(e) => {
                valuesChanged("ars_date", e.currentTarget.value);
              }}
            />
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            E.Coli:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.ars_ecoli}
                onChange={(e) => {
                  valuesChanged("ars_ecoli", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Entérocoques:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.ars_entero}
                onChange={(e) => {
                  valuesChanged("ars_entero", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>

        <div className="row mt-3">
          <div className="col">
            <b>Mesures Coliminder:</b>
          </div>
          <div className="col">
            <button
              className="btn-dark btn-small float-end"
              onClick={() => resetMeasures("coliminder")}
            >
              Nouvelles mesures
            </button>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Date:
          </label>
          <div className="col-9">
            <input
              type="date"
              className="form-control"
              defaultValue={dayValues.coliminder_date}
              onChange={(e) => {
                valuesChanged("coliminder_date", e.currentTarget.value);
              }}
            />
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            E.Coli:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.coliminder_ecoli}
                onChange={(e) => {
                  valuesChanged("coliminder_ecoli", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>
        <div className="form-group row">
          <label className="col-3 col-form-label" htmlFor="measures">
            Entérocoques:
          </label>
          <div className="col-9">
            <div className="input-group">
              <input
                type="number"
                className="form-control"
                defaultValue={dayValues.coliminder_entero}
                onChange={(e) => {
                  valuesChanged("coliminder_entero", e.currentTarget.value);
                }}
              />
              <div className="input-group-append">
                <div className="input-group-text">UFC/100 ml</div>
              </div>
            </div>
          </div>
        </div>
      </>
    )
  );
};

export const CheckListVisual = ({ dayValues, valueChanged }) => {
  const valuesChanged = (key, value) => {
    dayValues[key] = value;
    dayValues["touched"] = true;
    valueChanged(true);
  };

  return (
    dayValues && (
      <>
        <div className="row check">
          <div className="col-9">
            <h3>Visuel</h3>
          </div>
          <div className="col-3 col-checkbox">
            <input
              type="checkbox"
              checked={dayValues.visual_check}
              onChange={(e) => {
                valuesChanged("visual_check", e.currentTarget.checked);
              }}
            />
          </div>
          <div className="col-12">
            <div className="form-group row">
              <div className="col-sm-12">
                <div className="row">
                  <div className="col-sm-6">
                    <div className="row">
                      <div className="col-4 col-form-label">Date:</div>
                      <div className="col-8">
                        <input
                          type="date"
                          className="form-control"
                          defaultValue={dayValues.visual_date}
                          onChange={(e) => {
                            valuesChanged("visual_date", e.currentTarget.value);
                          }}
                        />
                      </div>
                    </div>
                  </div>
                  <div className="col-sm-6">
                    <div className="row">
                      <div className="col-4 col-form-label">T. eau:</div>
                      <div className="col-8">
                        <div className="input-group">
                          <input
                            type="number"
                            className="form-control"
                            min="0"
                            max="40"
                            defaultValue={dayValues.visual_t}
                            onChange={(e) => {
                              valuesChanged("visual_t", e.currentTarget.value);
                            }}
                          />
                          <div className="input-group-append">
                            <div className="input-group-text">°C</div>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>
                  <div className="col-sm-6">
                    <div className="row">
                      <div className="col-4 col-form-label">pH</div>
                      <div className="col-8">
                        <div className="input-group">
                          <input
                            type="number"
                            className="form-control"
                            step="0.1"
                            max="14"
                            defaultValue={dayValues.visual_ph}
                            onChange={(e) => {
                              valuesChanged("visual_ph", e.currentTarget.value);
                            }}
                          />
                        </div>
                      </div>
                    </div>
                  </div>
                  <div className="col-sm-6">
                    <div className="row">
                      <div className="col-4 col-form-label">Turbidité</div>
                      <div className="col-8">
                        <div className="input-group">
                          <input
                            type="number"
                            className="form-control"
                            max="500"
                            defaultValue={dayValues.visual_turb}
                            onChange={(e) => {
                              valuesChanged(
                                "visual_turb",
                                e.currentTarget.value
                              );
                            }}
                          />
                          <div className="input-group-append">
                            <div className="input-group-text">UTN</div>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
              <label className="col-form-label col-3">Observations</label>
              <div className="col-9">
                <textarea
                  className="form-control"
                  id="observations"
                  value={dayValues.visual_comments || ""}
                  onChange={(e) => {
                    valuesChanged("visual_comments", e.currentTarget.value);
                  }}
                />
              </div>
            </div>
          </div>
        </div>
      </>
    )
  );
};
