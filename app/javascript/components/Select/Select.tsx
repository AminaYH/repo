import React from "react";

import { TooltipIconButton } from "../Button";

export interface Option {
  value: string;
  label: string;
}

export interface AdditionalActionButton {
  type: "add";
  label: string;
  onClick: () => void;
}

interface SelectProps {
  label?: string;
  options: Option[];
  value: string | undefined;
  onChange: (e: React.ChangeEvent<HTMLSelectElement>) => void;
  additionnalActionButtons?: AdditionalActionButton[];
  selectClassName?: string;
}

const Select = ({
  label,
  options,
  value,
  onChange,
  additionnalActionButtons,
  selectClassName,
}: SelectProps) => {
  return (
    <div className="custom-select-wrapper">
      {label && <label className="custom-select-label">{label}</label>}
      <div className="custom-select-container">
        <select
          className={`custom-select-select ${selectClassName ?? ""}`}
          value={value}
          onChange={onChange}
          disabled={options.length === 0}
        >
          {options.length === 0 ? (
            <option disabled>Pas d&apos;options disponibles</option>
          ) : (
            options.map((opt) => (
              <option
                className="custom-select-option"
                key={opt.value}
                value={opt.value}
              >
                {opt.label}
              </option>
            ))
          )}
        </select>
        {additionnalActionButtons &&
          additionnalActionButtons.length > 0 &&
          additionnalActionButtons.map((action) => {
            if (action.type === "add") {
              return (
                <div
                  key={action.type}
                  className="custom-select-additionnal-action-button"
                >
                  <TooltipIconButton
                    icon={<i className="fas fa-plus"></i>}
                    onClick={action.onClick}
                    tooltipText={action.label}
                    tooltipPosition="left"
                  />
                </div>
              );
            }
            return;
          })}
      </div>
    </div>
  );
};

export default Select;
