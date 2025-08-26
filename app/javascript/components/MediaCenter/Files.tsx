import { useDropzone } from "react-dropzone";
import React, { useEffect, useRef, useState } from "react";
import {
  DropzoneUploaderProps,
  ItemDropdownProps,
  FileListProps,
  ProgressBarProps,
  DropzoneOverlayFilesProps,
} from "../../types/Document";

const ItemDropdown: React.FC<ItemDropdownProps> = ({
  item,
  isAdmin,
  rootFolder,
  handleDelete,
  renderNestedItems,
  handlePdfClick,
  isMoving,
}) => {
  const [showDropdown, setShowDropdown] = useState(false);
  const [flipLeft, setFlipLeft] = useState(false);
  const [measuring, setMeasuring] = useState(false);
  const dropdownRef = useRef<HTMLDivElement | null>(null);

  const [showSubDropdown, setShowSubDropdown] = useState(false);
  const [flipNested, setFlipNested] = useState(false);
  const [nestedMeasuring, setNestedMeasuring] = useState(false);
  const nestedMenuRef = useRef<HTMLDivElement | null>(null);

  // Toggle main dropdown, start measuring when opening
  const toggleDropdown = () => {
    if (!showDropdown) {
      setShowDropdown(true);
      setMeasuring(true);
      setShowSubDropdown(false);
      setFlipNested(false);
    } else {
      setShowDropdown(false);
      setFlipLeft(false);
    }
  };

  useEffect(() => {
    if (showDropdown && measuring) {
      const measure = () => {
        if (!dropdownRef.current) return;
        const rect = dropdownRef.current.getBoundingClientRect();
        const menuWidth = dropdownRef.current.offsetWidth || 160;
        const viewportWidth =
          window.innerWidth || document.documentElement.clientWidth;

        const shouldFlip = rect.left + menuWidth > viewportWidth;
        if (flipLeft !== shouldFlip) {
          setFlipLeft(shouldFlip);
        }
        setMeasuring(false);
      };
      const id = requestAnimationFrame(measure);
      return () => cancelAnimationFrame(id);
    }
    return undefined;
  }, [showDropdown, measuring]);

  const toggleSubDropdown = () => {
    if (!showSubDropdown) {
      setShowSubDropdown(true);
      setNestedMeasuring(true);
    } else {
      setShowSubDropdown(false);
      setFlipNested(false);
    }
  };

  useEffect(() => {
    if (showSubDropdown && nestedMeasuring) {
      const measureNested = () => {
        if (!nestedMenuRef.current) return;
        const rect = nestedMenuRef.current.getBoundingClientRect();
        const menuWidth = nestedMenuRef.current.offsetWidth || 160;
        const viewportWidth =
          window.innerWidth || document.documentElement.clientWidth;
        const shouldFlip = rect.left + menuWidth > viewportWidth;
        if (flipNested !== shouldFlip) {
          setFlipNested(shouldFlip);
        }
        setNestedMeasuring(false);
      };
      const id = requestAnimationFrame(measureNested);
      return () => cancelAnimationFrame(id);
    }
    return undefined;
  }, [showSubDropdown, nestedMeasuring]);
  useEffect(() => {
    const handleClickOutside = (event: MouseEvent) => {
      const dropdown = dropdownRef.current;
      const nested = nestedMenuRef.current;

      if (dropdown && !dropdown.contains(event.target as Node)) {
        if (!nested || !nested.contains(event.target as Node)) {
          setShowDropdown(false);
          setShowSubDropdown(false);
        }
      }
    };

    document.addEventListener("mousedown", handleClickOutside);
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
    };
  }, []);

  return (
    <div className="custom-dropdown position-relative">
      <button className="icon-button" onClick={toggleDropdown}>
        <i className="fas fa-ellipsis-v"></i>
      </button>

      {showDropdown && (
        <div
          ref={dropdownRef}
          className={`dropdown-menu ${
            flipLeft && !measuring ? "open-left" : ""
          }`}
          style={{ visibility: measuring ? "hidden" : "visible" }}
        >
          <button onClick={() => handlePdfClick(item.url || "")}>
            <i className="fas fa-eye"></i> View
          </button>

          {isAdmin && (
            <button onClick={() => handleDelete(item)}>
              <i className="fas fa-trash-alt"></i> Delete
            </button>
          )}

          {item.url && (
            <a href={item.url} download>
              <i className="fas fa-download"></i> Download
            </a>
          )}

          <div className="nested-dropdown">
            <button
              onClick={toggleSubDropdown}
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: "4px",
                whiteSpace: "nowrap",
              }}
            >
              <i className="fas fa-suitcase"></i> Déplacer vers
              {isMoving ? (
                <i
                  className="fas fa-spinner fa-spin"
                  style={{ fontSize: "0.8rem" }}
                />
              ) : (
                <i className="fas fa-caret-down"></i>
              )}
            </button>

            {showSubDropdown && (
              <div
                ref={nestedMenuRef}
                className={`nested-menu ${
                  flipNested && !nestedMeasuring ? "open-left" : ""
                }`}
                style={{ visibility: nestedMeasuring ? "hidden" : "visible" }}
              >
                {renderNestedItems(rootFolder, 0)}
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
};

export const FileList: React.FC<FileListProps> = ({
  files,
  setDraggedItem,
  setClickedItem,
  handlePdfClick,
  isAdmin,
  rootFolder,
  handleDelete,
  renderNestedItems,
  isMoving,
}) => {
  return (
    <>
      <div
        className="d-flex flex-wrap justify-content-start gap-3 mt-4"
        style={{ marginBottom: "16px" }}
      >
        {files.map((item) => (
          <div
            className="file-item d-flex flex-column align-items-start"
            key={item.id || item.name}
          >
            <div
              className="shadow-sm border-0 rounded-4"
              draggable
              onDragStart={() => {
                setDraggedItem(item);
              }}
              style={{
                width: "200px",
                backgroundColor: "rgba(255,255,255,0.19)",
              }}
            >
              <div
                className="d-flex flex-column position-relative"
                onClick={() => setClickedItem(item)}
                style={{
                  cursor: "grab",
                  padding: "0",
                  backgroundColor: "transparent",
                }}
              >
                <div style={{ padding: "10px" }}>
                  <div className="d-flex justify-content-between align-items-center mb-2">
                    <div
                      className=" text-truncate"
                      title={item.name}
                      style={{ fontSize: "0.95rem", maxWidth: "150px" }}
                    >
                      {item.name}
                    </div>

                    <ItemDropdown
                      item={item}
                      isAdmin={isAdmin}
                      rootFolder={rootFolder}
                      handleDelete={handleDelete}
                      renderNestedItems={renderNestedItems}
                      handlePdfClick={handlePdfClick}
                      isMoving={isMoving}
                    />
                  </div>

                  {item.previewUrl ? (
                    <img
                      src={item.previewUrl}
                      alt={item.name}
                      className="border rounded"
                      style={{
                        width: "100%",
                        height: "220px",
                        objectFit: "contain",
                        cursor: "pointer",
                      }}
                      draggable={false}
                      onClick={() => handlePdfClick(item.url || "")}
                    />
                  ) : (
                    (() => {
                      const ext =
                        (item.name ?? "").split(".").pop()?.toLowerCase() || "";
                      let iconClass = "fas fa-file";
                      if (ext === "zip") iconClass = "fas fa-file-archive";
                      else if (ext === "docx") iconClass = "fas fa-file-word";
                      else if (ext === "pdf") iconClass = "fas fa-file-pdf";

                      return (
                        <i
                          className={`${iconClass} border rounded`}
                          style={{
                            fontSize: "6rem",
                            width: "100%",
                            height: "220px",
                            display: "flex",
                            justifyContent: "center",
                            alignItems: "center",
                            cursor: "pointer",
                          }}
                          aria-hidden="true"
                        ></i>
                      );
                    })()
                  )}
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>
    </>
  );
};
export const DropzoneUploader = ({ onDrop }: DropzoneUploaderProps) => {
  const { getRootProps, getInputProps, isDragActive } = useDropzone({ onDrop });

  return (
    <div
      className="d-flex justify-content-center"
      style={{
        display: "flex",
        flexWrap: "wrap",
        gap: "16px",
        marginBottom: "16px",
      }}
    >
      <div
        {...getRootProps()}
        className={`d-flex flex-column align-items-center justify-content-center text-center p-5 rounded-3 border border-dashed ${
          isDragActive ? "border-primary bg-light" : "border-secondary bg-white"
        }`}
        style={{
          cursor: "pointer",
          minHeight: "200px",
          width: "100%",
          maxWidth: "500px",
          transition: "all 0.3s ease",
        }}
      >
        <input {...getInputProps()} />
        <i
          className="bi bi-cloud-arrow-up-fill  mb-3"
          style={{ fontSize: "2.5rem" }}
        ></i>
        <p className="fs-5  m-0">
          {isDragActive ? (
            <span className="">Déposez vos fichiers ici</span>
          ) : (
            <>
              <strong>Déposez</strong> vos fichiers ici
              <br />
              ou <span className="text-primary">cliquez</span> pour en
              sélectionner.
            </>
          )}
        </p>
      </div>
    </div>
  );
};

export const UploadingProgressBar = ({
  uploadProgress,
  uploadState,
}: ProgressBarProps) => {
  const message =
    uploadState === "uploading"
      ? `Envoi en cours ${uploadProgress}%`
      : uploadState === "finalizing"
      ? "Finalisation"
      : null;

  return message ? (
    <div
      className="progress"
      onClick={(e) => {
        e.stopPropagation();
      }}
    >
      <i className="fas fa-spinner fa-spin" style={{ fontSize: 25 }} />
      <span>{message}</span>
    </div>
  ) : null;
};

export const DropzoneOverlayFiles = ({
  isHovered,
  setIsHovered,
  handleFileUpload,
}: DropzoneOverlayFilesProps) => {
  if (!isHovered) return null;
  return (
    <div
      onDragEnter={(e) => {
        if (e.dataTransfer.types.includes("Files")) {
          setIsHovered(true);
        }
      }}
      onDragOver={(e) => {
        if (e.dataTransfer.types.includes("Files")) {
          e.preventDefault();
        }
      }}
      onDrop={(e) => {
        e.preventDefault();
        setIsHovered(false);
        const files = Array.from(e.dataTransfer.files);
        if (files.length > 0) {
          handleFileUpload(files);
        }
      }}
      onDragLeave={() => {
        setIsHovered(false);
      }}
      className="droppedOver"
    >
      <p
        style={{
          color: "#fff",
          textAlign: "center",
          marginTop: "40vh",
        }}
      >
        Déposez les fichiers ici
      </p>
    </div>
  );
};
