import React from "react";
import { Tooltip } from "../Tooltip";

interface ColorPickerProps {
  value: string;
  onChange: (color: string) => void;
  className?: string;
}

export const ColorPicker: React.FC<ColorPickerProps> = ({
  value,
  onChange,
  className = "",
}) => {
  return (
    <Tooltip text="Couleur">
      <div className={`custom-color-picker-container ${className}`}>
        <span className="custom-color-picker-preview">A</span>
        <input
          type="color"
          className="custom-color-picker-input"
          value={value}
          onChange={(e) => onChange(e.target.value)}
        />
      </div>
    </Tooltip>
  );
};

export default ColorPicker;
