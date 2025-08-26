import React from "react";
import { createPortal } from "react-dom";
import { ValidateButton, CancelButton, CloseIconButton } from "../Button";

const Modal = ({
  title,
  children,
  onClose,
  onValidate,
  hasActionButtons = true,
  disableValidation = false,
}: {
  title: string;
  children: React.ReactNode;
  onClose: () => void;
  onValidate: () => void;
  hasActionButtons?: boolean;
  disableValidation?: boolean;
}) => {
  const handleBackdropClick = (e: React.MouseEvent<HTMLDivElement>) => {
    if (e.target === e.currentTarget) {
      onClose();
    }
  };

  return createPortal(
    <div className="custom-modal-backdrop" onClick={handleBackdropClick}>
      <div className="custom-modal-dialog">
        <div className="custom-modal-icon-button-container">
          <CloseIconButton onClose={onClose} />
        </div>
        <h2 className="custom-modal-title">{title}</h2>
        <div className="custom-modal-content-container">{children}</div>
        {hasActionButtons && (
          <div className="custom-modal-button-container">
            <CancelButton text="Annuler" onCancel={onClose} />
            <ValidateButton
              text="Valider"
              onValidate={onValidate}
              disabled={disableValidation}
            />
          </div>
        )}
      </div>
    </div>,
    document.body
  );
};

export default Modal;
