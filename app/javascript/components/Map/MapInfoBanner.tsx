import React from "react";
import { CancelButton, ValidateButton } from "../Button";

const MapInfoBanner = ({
  text,
  handleValidate,
  handleCancel,
  isPending = false,
  isFinal = false,
}: {
  text: string;
  handleValidate?: () => void;
  handleCancel?: () => void;
  isPending?: boolean;
  isFinal?: boolean;
}) => {
  return (
    <div className="custom-banner-container" role="alert">
      <p className="custom-banner-text">
        <i className="fas fa-info"></i>&nbsp;&nbsp;
        {text}
      </p>
      {(handleValidate || handleCancel) && (
        <div className="custom-banner-button-container">
          {isFinal && handleValidate ? (
            <ValidateButton
              text="OK"
              onValidate={handleValidate}
              isLoading={isPending}
              disabled={isPending}
            />
          ) : (
            <>
              {handleValidate && (
                <ValidateButton
                  text="Valider"
                  onValidate={handleValidate}
                  isLoading={isPending}
                  disabled={isPending}
                />
              )}
              {handleCancel && (
                <CancelButton
                  text="Annuler"
                  onCancel={handleCancel}
                  disabled={isPending}
                />
              )}
            </>
          )}
        </div>
      )}
    </div>
  );
};

export default MapInfoBanner;
