import axios from "axios";
import React, { useEffect, useState } from "react";
import { useFieldArray } from "react-hook-form";

const IntervalFormControl = ({
  intervals,
  name,
  setValue,
  getValues,
  register,
  errors,
  watch,
  control,
}) => {
  const [intervalColors, setIntervalColors] = useState([]);
  const watchintervalFields = watch(name, intervals);

  const {
    fields: intervalFields,
    append: appendInterval,
    remove: removeInterval,
  } = useFieldArray({
    control,
    name: name,
  });

  useEffect(() => {
    updateIntervalFieldsColors();
  }, [watchintervalFields]);

  // generate new colors depending on intervalfields
  const updateIntervalFieldsColors = () => {
    axios
      .get(`/layer_styles/gradient/${intervalFields.length - 1}.json`)
      .then((res) => setIntervalColors(res.data));
  };

  useEffect(() => {
    // Set default value for time interval if empty
    if (!intervalFields.length) {
      appendInterval({ from: 0, to: 24 });
      updateIntervalFieldsColors();
    }
  });

  return (
    <div>
      {intervalFields.map((item, index) => {
        return (
          <div className="row" key={`interval-${item.id}`}>
            <div className="col-sm-3 interval-form">
              <input
                type="number"
                step="1"
                {...register(`${name}[${index}].from`, { required: true })}
                className={`form-control ${
                  errors && errors[index] && errors[index].from
                    ? "is-invalid"
                    : "nope"
                }`}
                defaultValue={
                  index == 0
                    ? intervalFields[index] &&
                      (getValues(`${name}[${index}].from`) ||
                        intervalFields[index].from)
                    : undefined
                }
                value={
                  index > 0
                    ? intervalFields[index] &&
                      (getValues(`${name}[${index}].from`) ||
                        intervalFields[index].from)
                    : undefined
                }
                readOnly={index > 0}
              />
              {errors && errors[index] && errors[index].from && (
                <div className="invalid-feedback">{errors[index].from}</div>
              )}
            </div>
            <div className="col-sm-1"> à </div>
            <div className="col-sm-3">
              <input
                type="number"
                step="1"
                {...register(`${name}[${index}].to`, { required: true })}
                className={`form-control ${
                  errors && errors[index] && errors[index].to
                    ? "is-invalid"
                    : ""
                }`}
                name={`${name}[${index}].to`}
                defaultValue={intervalFields[index] && intervalFields[index].to}
                onChange={(e) => {
                  if (intervalFields[index + 1]) {
                    setValue(
                      `${name}[${index + 1}].from`,
                      e.currentTarget.value,
                      { shouldDirty: true },
                    );
                    setValue(`${name}[${index}].to`, e.currentTarget.value, {
                      shouldDirty: true,
                    });
                  }
                }}
              />
              {errors && errors[index] && errors[index].to && (
                <div className="invalid-feedback">{errors[index].to}</div>
              )}
            </div>
            <div
              className="col-sm-1"
              id={`color-cell-${index}`}
              key={`interval-${item.id}`}
              style={{ backgroundColor: intervalColors[index] }}
            ></div>
            <div className="col-sm-1">
              <button
                className="btn btn-link"
                onClick={() => removeInterval(index)}
                type="button"
              >
                <i className="fas fa-times text-danger"></i>
              </button>
            </div>
          </div>
        );
      })}
      <div className="col-8 p-4 text-right">
        <button
          className="btn btn-primary"
          id="add-interval-button"
          type="button"
          onClick={() => {
            appendInterval({
              from: intervalFields[intervalFields.length - 1]
                ? getValues(`${name}[${intervalFields.length - 1}].to`)
                : 0,
              to: intervalFields[intervalFields.length - 1]
                ? parseInt(
                    getValues(`${name}[${intervalFields.length - 1}].to`),
                    10,
                  ) +
                    (parseInt(
                      getValues(`${name}[${intervalFields.length - 1}].to`),
                      10,
                    ) -
                      parseInt(
                        getValues(`${name}[${intervalFields.length - 1}].from`),
                        10,
                      )) || 1
                : 1,
            });
            updateIntervalFieldsColors();
          }}
        >
          Ajouter
        </button>
      </div>
    </div>
  );
};

export default IntervalFormControl;
