import React, { useState } from "react";

export interface Option {
  value: number;
  label: string;
  icon?: React.ReactNode;
}

interface SelectProps {
  name: string;
  label?: string;
  dropdownLabel?: string;
  options: Option[];
  value: number;
  onChange: (value: number) => void;
  disabled?: boolean;
}

const HazardSelect = ({
  name,
  label,
  dropdownLabel,
  options,
  value,
  onChange,
  disabled = false,
}: SelectProps) => {
  const [isOpen, setIsOpen] = useState(false);
  const selected = options.find((opt) => opt.value === value);
  const isDisabled = disabled || options.length <= 1;

  return (
    <div className="custom-hazard-select-container">
      <input type="hidden" name={name} value={value} />
      {label && (
        <label className="custom-hazard-select-label">
          <h5>{label} :</h5>
        </label>
      )}

      <div
        className="custom-hazard-select-trigger-wrapper"
        onClick={() => {
          if (!isDisabled) {
            setIsOpen((prev) => !prev);
          }
        }}
      >
        <div className="custom-hazard-select-trigger-content">
          {selected?.icon && (
            <span className="custom-hazard-select-icon">{selected.icon}</span>
          )}
          <span className="custom-hazard-select-text">{selected?.label}</span>
        </div>
        {!isDisabled && <span className="custom-hazard-select-chevron">▾</span>}
      </div>

      {isOpen && (
        <ul className="custom-hazard-select-dropdown">
          {dropdownLabel && (
            <li
              className="custom-hazard-select-dropdown-label"
              aria-disabled="true"
            >
              {dropdownLabel}
            </li>
          )}
          {options.map((option) => (
            <li
              key={option.value}
              className="custom-hazard-select-option"
              onClick={() => {
                onChange(option.value);
                setIsOpen(false);
              }}
            >
              <span className="custom-hazard-select-option-text">
                {option.label}
              </span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
};

export default HazardSelect;
