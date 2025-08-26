import React from "react";
import { createPortal } from "react-dom";
import { ValidateButton, CancelButton, CloseIconButton } from "../Button";

const FormModal = ({
  id,
  title,
  children,
  onClose,
  onSubmit,
  hasActionButtons = true,
  disableValidation = false,
}: {
  id: string;
  title: string;
  children: React.ReactNode;
  onClose: () => void;
  onSubmit: () => void;
  hasActionButtons?: boolean;
  disableValidation?: boolean;
}) => {
  const handleBackdropClick = (e: React.MouseEvent<HTMLDivElement>) => {
    if (e.target === e.currentTarget) {
      onClose();
    }
  };

  const handleFormSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    onSubmit();
  };

  return createPortal(
    <form id={id} onSubmit={handleFormSubmit}>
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
                disabled={disableValidation}
                type="submit"
              />
            </div>
          )}
        </div>
      </div>
    </form>,
    document.body
  );
};

export default FormModal;
