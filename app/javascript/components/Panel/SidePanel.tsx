import React from "react";
import { CloseIconButton } from "../Button";

const SidePanel = ({
  open,
  onClose,
  children,
}: {
  open: boolean;
  onClose: () => void;
  children: React.ReactNode;
}) => {
  return (
    <div className={`custom-side-panel-container ${open ? "visible" : ""}`}>
      <div className="custom-side-panel-close-icon-button-container">
        <CloseIconButton onClose={onClose} />
      </div>
      {children}
    </div>
  );
};

export default SidePanel;
