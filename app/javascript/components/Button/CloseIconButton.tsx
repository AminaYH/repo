import React from "react";

const CloseIconButton = ({ onClose }: { onClose: () => void }) => {
  return (
    <button
      type="button"
      className="custom-close-icon-button"
      onClick={onClose}
    >
      <i className="fas fa-times custom-close-icon"></i>
    </button>
  );
};

export default CloseIconButton;
