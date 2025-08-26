import React from "react";

const CancelButton = ({
  text,
  onCancel,
  disabled = false,
}: {
  text: string;
  onCancel: () => void;
  disabled?: boolean;
}) => {
  return (
    <button
      type="button"
      className="custom-cancel-button"
      onClick={onCancel}
      disabled={disabled}
    >
      {text}
    </button>
  );
};

export default CancelButton;
