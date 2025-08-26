import React, { RefObject } from "react";
import useCurrentUser from "./Users/CurrentUser";

type DocumentCardHeaderProps = {
  filter: string;
  setFilter: (value: string) => void;
  inputRef: RefObject<HTMLInputElement>;
  handleFileUpload: (files: File[]) => void;
  handleButtonClick: (e: React.MouseEvent<HTMLButtonElement>) => void;
  setShowCreateFolderModal: (value: boolean) => void;
};

export const Header: React.FC<DocumentCardHeaderProps> = ({
  filter,
  setFilter,
  inputRef,
  handleFileUpload,
  handleButtonClick,
  setShowCreateFolderModal,
}) => {
  const currentUser = useCurrentUser();
  return (
    <div className="card-header position-relative">
      <h2>Documents</h2>
      <div
        style={{ position: "absolute", top: 8, left: 0 }}
        className="container-fluid d-flex justify-content-end"
      >
        <div className="col-xl-2 col-md-3 col-sm-4 col-xs-12 offset-md-3 offset-xl-6 position-relative">
          <input
            className="form-control"
            id="plans-filter"
            type="text"
            placeholder="Filtrer..."
            value={filter}
            onChange={(e) => setFilter(e.target.value)}
            onKeyUp={(e) => setFilter(e.target.value)}
          />
          {filter && (
            <a
              className="clear-btn"
              role="button"
              id="plans-filter-clear"
              onClick={() => setFilter("")}
            >
              <i className="fas fa-times-circle"></i>
            </a>
          )}
        </div>

        <input
          ref={inputRef}
          type="file"
          hidden
          multiple
          onChange={(e) => {
            if (e.target.files) {
              const filesArray = Array.from(e.target.files);
              handleFileUpload(filesArray);
              e.target.value = "";
            }
          }}
        />
        {currentUser?.isAdmin && (
          <>
            <button className="btn dark-btn" onClick={handleButtonClick}>
              <i className="fas fa-file"></i>
              <span className="d-none d-sm-inline"> Ajouter un fichier </span>
            </button>

            <button
              className="btn dark-btn"
              onClick={() => setShowCreateFolderModal(true)}
            >
              <i className="fas fa-folder"></i>
              <span className="d-none d-sm-inline"> Ajouter un dossier </span>
            </button>
          </>
        )}
      </div>
    </div>
  );
};
