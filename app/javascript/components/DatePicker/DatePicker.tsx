import React from "react";
import ReactDatePicker, { registerLocale } from "react-datepicker";
import { fr } from "date-fns/locale/fr";
registerLocale("fr", fr);

const DatePicker = ({
  label,
  selectedDate,
  handleChange,
  minDate,
}: {
  label?: string;
  selectedDate: Date | null;
  handleChange: (date: Date | null) => void;
  minDate?: Date | null;
}) => {
  return (
    <div className="custom-date-picker-wrapper">
      {label && <label className="custom-date-picker-label">{label}</label>}
      <div className="custom-date-picker-container">
        <ReactDatePicker
          locale="fr"
          dateFormat="dd/MM/yyyy"
          selected={selectedDate}
          onChange={handleChange}
          popperPlacement="top"
          className="custom-date-picker-input"
          minDate={minDate ? minDate : undefined}
        />
      </div>
    </div>
  );
};
export default DatePicker;
