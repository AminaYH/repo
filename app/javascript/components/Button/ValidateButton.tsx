import React from "react";
import { Loader } from "../Loader";

const ValidateButton = ({
  text,
  icon,
  onValidate,
  isLoading,
  disabled,
  type = "button",
}: {
  text?: string;
  icon?: React.ReactNode;
  onValidate?: () => void;
  isLoading?: boolean;
  disabled?: boolean;
  type?: "button" | "submit";
}) => {
  return (
    <button
      type={type}
      className="custom-validate-button"
      onClick={onValidate}
      disabled={disabled}
    >
      {isLoading ? (
        <Loader />
      ) : (
        <>
          {icon && <span className="custom-validate-button-icon">{icon}</span>}
          {text && <span className="custom-validate-button-text">{text}</span>}
        </>
      )}
    </button>
  );
};

export default ValidateButton;
