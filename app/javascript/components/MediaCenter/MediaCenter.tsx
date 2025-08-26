import React, { useEffect, useRef, useState } from "react";
import { Modal } from "react-bootstrap";
import * as pdfjsLib from "pdfjs-dist";
import useCurrentUser from "../Users/CurrentUser";
import KeyrosModal from "../Modal";
import {
  addHoverClass,
  getAllFiles,
  getDragHandlers,
  getFilesToShow,
  removeHoverClass,
} from "../../utils";
import { DocumentItem } from "../../types/Document";
import { FolderList } from "./Folders";
import {
  DropzoneUploader,
  FileList,
  UploadingProgressBar,
  DropzoneOverlayFiles,
} from "./Files";
import { Header } from "../header";
import { DocumentBreadcrumb } from "./DocumentBreadcrumb";
import axios from "axios";

const MediaCenter = () => {
  const organisationId = location.search.substring(5);
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;
  const [rootFolder, setRootFolder] = useState<DocumentItem | undefined>(
    undefined
  );
  const [currentFolder, setCurrentFolder] = useState<DocumentItem | null>(null);
  const [breadcrumbPath, setBreadcrumbPath] = useState<DocumentItem[]>([]);
  const [showModal, setShowModal] = useState(false);
  const [pdfUrl, setPdfUrl] = useState("");
  const inputRef = useRef<HTMLInputElement>(null);
  const [draggedItem, setDraggedItem] = useState<DocumentItem | null>(null);
  const [showDeleteModal, setShowDeleteModal] = useState(false);
  const [itemToDelete, setItemToDelete] = useState<DocumentItem | null>(null);
  const [filter, setFilter] = useState("");
  const [showCreateFolderModal, setShowCreateFolderModal] = useState(false);
  const [newFolderName, setNewFolderName] = useState("");
  const [clickedItem, setClickedItem] = useState<DocumentItem | null>(null);
  const [loadingFiles, setLoadingFiles] = React.useState(true);
  const [uploadProgress, setUploadProgress] = useState<number>(0);
  const [uploadState, setUploadState] = useState("idle");
  const [isHovered, setIsHovered] = useState(false);

  const csrfToken = document
    .querySelector('meta[name="csrf-token"]')
    ?.getAttribute("content");
  const isRootFolder =
    breadcrumbPath.length === 0 || currentFolder?.name === "Root";

  const parentFolder = breadcrumbPath[breadcrumbPath.length - 2];

  const filesToShow = getFilesToShow(
    rootFolder!,
    currentFolder!,
    filter,
    getAllFiles
  );
  const getNewPath = (folder: DocumentItem): string => folder.path;
  function addCsrfToken(
    headers: Record<string, string>
  ): Record<string, string> {
    if (typeof csrfToken === "string") {
      return { ...headers, "X-CSRF-Token": csrfToken };
    }
    return headers;
  }

  const url =
    `/media_center.json` + (organisationId ? "?oid=" + organisationId : "");

  useEffect(() => {
    setUploadProgress(0);
    setLoadingFiles(true);
    axios
      .get<DocumentItem>(url)
      .then((resp) => {
        const data = resp.data;
        console.log("Data:", resp.data);

        setRootFolder(data);
        const savedPath = JSON.parse(
          localStorage.getItem("lastFolderPath") || "[]"
        );
        let folder = data;
        const pathTrace = [data];
        for (const folderName of savedPath.slice(1)) {
          const next = folder.children?.find(
            (child: DocumentItem) => child.name === folderName
          );
          if (!next) break;
          folder = next;
          pathTrace.push(folder);
        }
        setCurrentFolder(folder);
        setBreadcrumbPath(pathTrace);
        setLoadingFiles(false);
      })
      .catch((error) => {
        console.error("Error fetching root folder:", error);
      });
  }, []);

  const handleFolderClick = (folder: DocumentItem) => {
    setCurrentFolder(folder);
    setBreadcrumbPath((prev) => {
      const newPath = [...prev, folder];
      localStorage.setItem(
        "lastFolderPath",
        JSON.stringify(newPath.map((f) => f.name))
      );
      return newPath;
    });
  };
  const handleBreadcrumbClick = (index: number) => {
    const newPath = breadcrumbPath.slice(0, index + 1);
    setBreadcrumbPath(newPath);
    localStorage.setItem(
      "lastFolderPath",
      JSON.stringify(newPath.map((f) => f.name))
    );
    setCurrentFolder(newPath[newPath.length - 1]);
  };
  const handlePdfClick = (url: string) => {
    setPdfUrl(url);
    setShowModal(true);
  };
  const handleClose = () => setShowModal(false);
  const handleButtonClick = (e: React.MouseEvent<HTMLButtonElement>) => {
    e.preventDefault();
    if (!inputRef || !inputRef.current) return;
    inputRef.current.click();
  };

  const renderPdfPreview = async (url: string, canvasId: string) => {
    try {
      const loadingTask = pdfjsLib.getDocument(url);
      const pdfDoc = await loadingTask.promise;
      const page = await pdfDoc.getPage(1);
      const scale = 0.4;
      const viewport = page.getViewport({ scale });
      const canvas = document.getElementById(
        canvasId
      ) as HTMLCanvasElement | null;
      const context = canvas?.getContext("2d");
      if (!canvas || !context) return;
      canvas.width = viewport.width;
      canvas.height = viewport.height;
      const renderTask = page.render({ canvasContext: context, viewport });
      await renderTask.promise;
    } catch (error) {
      console.error("Error rendering PDF preview:", error);
    }
  };
  const handleDelete = (item: DocumentItem) => {
    setItemToDelete(item);
    setShowDeleteModal(true);
  };
  const handleDeleteConfirm = async (item: DocumentItem) => {
    if (!item.id) return;
    try {
      const res = await fetch(`/media_center/${item.id}`, {
        method: "DELETE",
        headers: addCsrfToken({
          "Content-Type": "application/json",
        }),
      });
      if (res.ok) {
        refreshFolders();
      }
    } catch (err) {
      console.error("Erreur:", err);
    }
  };
  const handleCreateFolderClick = async (folderName: string) => {
    if (!folderName || folderName.trim() === "" || !currentFolder) return;

    const newFolder: DocumentItem = {
      path: currentFolder.path + "/" + folderName,
      id: Date.now(),
      name: folderName,
      type: "folder",
      children: [],
    };

    const updatedFolder = {
      ...currentFolder,
      children: [...(currentFolder.children || []), newFolder],
    };

    setRootFolder((prevRoot) => {
      if (!prevRoot) return undefined;

      const updateChildren = (folder: DocumentItem): DocumentItem => {
        if (folder.id === currentFolder.id) return updatedFolder;
        return {
          ...folder,
          children: folder.children?.map(updateChildren) || [],
        };
      };

      return updateChildren(prevRoot);
    });

    setCurrentFolder(updatedFolder);
  };

  const handleCreateFolder = (name: string) => {
    handleCreateFolderClick(name);
  };

  const handleFileUpload = async (files: File[]) => {
    if (!files.length || !currentFolder) return;
    setUploadState("uploading");

    const folderPath = breadcrumbPath
      .filter((item) => item.name.toLowerCase() !== "root")
      .map((item) => item.name.toLowerCase())
      .join("/");

    for (const file of files) {
      const formData = new FormData();
      formData.append("file", file);
      formData.append("folder_path", `/${folderPath}`);

      const headers: Record<string, string> = {};
      if (csrfToken) {
        headers["X-CSRF-Token"] = csrfToken;
      }

      try {
        await axios.post(
          `/media_center` + (organisationId ? "?oid=" + organisationId : ""),
          formData,
          {
            headers,
            onUploadProgress: (progressEvent) => {
              const percent = Math.round(
                (progressEvent.loaded * 100) / (progressEvent.total || 1)
              );
              setUploadProgress(percent);
            },
          }
        );
        if (uploadProgress === 100) setUploadState("finalizing");

        const updatedResponse = await fetch(url);
        const updatedData: DocumentItem = await updatedResponse.json();
        setUploadState("done");
        let folder = updatedData;
        const newBreadcrumb = [folder];

        for (let i = 1; i < breadcrumbPath.length; i++) {
          const name = breadcrumbPath[i].name;
          const match = folder.children?.find((child) => child.name === name);
          if (!match) break;
          folder = match;
          newBreadcrumb.push(folder);
        }

        setRootFolder(updatedData);
        setCurrentFolder(folder);
        setBreadcrumbPath(newBreadcrumb);
      } catch {
        console.error("Upload error");
      }
    }
  };
  const [isMoving, setIsMoving] = useState(false);

  const renderNestedItems = (
    item: DocumentItem | undefined,
    level: number = 0
  ): React.ReactNode => {
    if (item?.type !== "folder") return null;

    const hasChildFolders = item.children?.some(
      (child: DocumentItem) => child.type === "folder"
    );
    const pathSegments = item?.path.split("/").filter(Boolean);
    const isRoot = pathSegments.length === 0;
    const isCurrentFolderRoot = currentFolder?.path === "/";

    return (
      <>
        {!(isRoot && isCurrentFolderRoot) && (
          <div
            className="nested-folder-item"
            style={{ paddingLeft: `${level * 16}px` }}
            onClick={() => handleFileDeplacement(item)}
          >
            <i className="fas fa-folder folder-icon" />
            <span className="folder-name">{isRoot ? "..." : item.name}</span>
          </div>
        )}
        {hasChildFolders &&
          item?.children
            ?.filter((child) => child.type === "folder")
            .map((child) => renderNestedItems(child, level + 1))}
      </>
    );
  };

  const updateDocumentPath = async (documentId: number, newPath: string) => {
    const response = await fetch(`/media_center/${documentId}/update_path`, {
      method: "PATCH",
      headers: addCsrfToken({ "Content-Type": "application/json" }),
      body: JSON.stringify({ document_id: documentId, new_path: newPath }),
    });
    if (!response.ok) throw new Error("Failed to move the document.");
    return response.json();
  };
  const refreshFolders = async () => {
    const updatedResponse = await fetch(url);
    const newData = await updatedResponse.json();

    const savedPath = JSON.parse(
      localStorage.getItem("lastFolderPath") || "[]"
    );
    let folder = newData;
    const pathTrace = [newData];

    for (const folderName of savedPath.slice(1)) {
      const next = folder.children?.find(
        (child: DocumentItem) => child.name === folderName
      );
      if (!next) break;
      folder = next;
      pathTrace.push(folder);
    }

    setRootFolder(newData);
    setCurrentFolder(folder);
    setBreadcrumbPath(pathTrace);
  };

  const handleDrop = async (
    targetFolder: DocumentItem,
    e: React.DragEvent<HTMLElement>
  ) => {
    e.preventDefault();
    e.stopPropagation();

    if (!draggedItem || draggedItem.type !== "file" || !draggedItem.id) return;
    const newPath = getNewPath(targetFolder);
    console.log(draggedItem);
    console.log(newPath);
    console.log(targetFolder);

    try {
      await updateDocumentPath(draggedItem.id, newPath);
      await refreshFolders();
    } catch (error) {
      console.error("Error during file move:", error);
    }
  };
  const handleFileDeplacement = async (targetFolderOnClick: DocumentItem) => {
    if (!clickedItem?.id) return;
    const newPath = getNewPath(targetFolderOnClick);
    setIsMoving(true);

    try {
      await updateDocumentPath(clickedItem.id, newPath);
      await refreshFolders();
      setIsMoving(false);
    } catch (error) {
      console.error("Error during file move:", error);
    }
  };
  const goToParentFolder = () => {
    if (breadcrumbPath.length > 1) {
      const newPath = breadcrumbPath.slice(0, breadcrumbPath.length - 1);
      setCurrentFolder(parentFolder);
      setBreadcrumbPath(newPath);
      localStorage.setItem(
        "lastFolderPath",
        JSON.stringify(newPath.map((f) => f.name))
      );
    }
  };
  useEffect(() => {
    currentFolder?.children?.forEach((item) => {
      if (item.type === "file" && !item.previewUrl && item.url) {
        const canvas = document.getElementById(`canvas-${item.id}`);
        if (canvas) {
          renderPdfPreview(item.url, `canvas-${item.id}`);
        }
      }
    });
  }, [currentFolder]);
  return (
    <div className="card media-center">
      <Header
        filter={filter}
        setFilter={setFilter}
        inputRef={inputRef}
        handleFileUpload={handleFileUpload}
        handleButtonClick={handleButtonClick}
        setShowCreateFolderModal={setShowCreateFolderModal}
      />
      <div className="card-body">
        <div className="card-body">
          <DocumentBreadcrumb
            rootFolder={rootFolder}
            isRootFolder={isRootFolder}
            breadcrumbPath={breadcrumbPath}
            handleBreadcrumbClick={handleBreadcrumbClick}
            handleDrop={handleDrop}
            getDragHandlers={getDragHandlers}
            addHoverClass={addHoverClass}
            removeHoverClass={removeHoverClass}
          />

          {currentFolder?.children?.some((item) => item.type === "folder") && (
            <h3>Dossiers</h3>
          )}
          <FolderList
            currentFolder={currentFolder}
            isRootFolder={isRootFolder}
            parentFolder={parentFolder}
            goToParentFolder={goToParentFolder}
            handleFolderClick={handleFolderClick}
            getDragHandlers={getDragHandlers}
            handleDrop={handleDrop}
            addHoverClass={addHoverClass}
            removeHoverClass={removeHoverClass}
            folders={[]}
          />
          <h3 className="mt-2">Fichiers</h3>
          {loadingFiles ? (
            <div className="loader-container mt-5">
              <div
                className="loader mt-5"
                role="status"
                aria-label="Loading"
              ></div>
            </div>
          ) : filesToShow.length === 0 ? (
            <div className="mt-5 pt-5">
              <DropzoneUploader onDrop={handleFileUpload} />
            </div>
          ) : (
            <div
              onDragEnter={(e) => {
                e.preventDefault();
                e.stopPropagation();
                if (e.dataTransfer.types.includes("Files")) {
                  setIsHovered(true);
                }
              }}
              style={{ position: "relative" }}
            >
              {isHovered && (
                <DropzoneOverlayFiles
                  isHovered={isHovered}
                  setIsHovered={setIsHovered}
                  handleFileUpload={handleFileUpload}
                />
              )}

              <div className="d-flex flex-wrap justify-content-start gap-4 drag">
                {filesToShow.map((file: DocumentItem, index: number) => (
                  <FileList
                    key={index}
                    files={[file]}
                    setDraggedItem={setDraggedItem}
                    setClickedItem={setClickedItem}
                    handlePdfClick={handlePdfClick}
                    isAdmin={isAdmin}
                    rootFolder={rootFolder}
                    handleDelete={handleDelete}
                    renderNestedItems={renderNestedItems}
                    isMoving={isMoving}
                  />
                ))}
              </div>
            </div>
          )}

          <KeyrosModal
            show={showDeleteModal}
            title="Delete Document"
            onHide={() => setShowDeleteModal(false)}
            size="sm"
            centered
            footer={
              <div className="text-center space-x-2">
                <button
                  className="btn dark-btn"
                  onClick={() => setShowDeleteModal(false)}
                >
                  Cancel
                </button>
                <button
                  className="btn dark-btn"
                  onClick={async () => {
                    if (itemToDelete) {
                      await handleDeleteConfirm(itemToDelete);
                      setShowDeleteModal(false);
                    }
                  }}
                >
                  Confirm
                </button>
              </div>
            }
          >
            <p
              style={{
                overflow: "hidden",
                textOverflow: "ellipsis",
                whiteSpace: "nowrap",
              }}
            >
              Vous allez supprimer <strong>{itemToDelete?.name}</strong>
            </p>
          </KeyrosModal>

          {/* PDF Modal */}
          <Modal show={showModal} onHide={handleClose} size="lg" centered>
            <Modal.Header closeButton>
              <Modal.Title></Modal.Title>
            </Modal.Header>
            <Modal.Body>
              <iframe
                src={pdfUrl}
                width="100%"
                height="600px"
                title="PDF Preview"
              />
            </Modal.Body>
          </Modal>
          <KeyrosModal
            show={showCreateFolderModal}
            title="Créer un nouveau dossier"
            onHide={() => {
              setNewFolderName("");
              setShowCreateFolderModal(false);
            }}
            size="sm"
            centered
            footer={
              <div className="text-center space-x-2">
                <button
                  className="btn dark-btn"
                  onClick={() => {
                    setNewFolderName("");
                    setShowCreateFolderModal(false);
                  }}
                >
                  Annuler
                </button>
                <button
                  className="btn dark-btn"
                  onClick={() => {
                    if (newFolderName.trim() !== "") {
                      handleCreateFolder(newFolderName);
                      setNewFolderName("");
                      setShowCreateFolderModal(false);
                    }
                  }}
                >
                  Créer
                </button>
              </div>
            }
          >
            <div className="form-group">
              <label>Nom du dossier</label>
              <input
                type="text"
                className="form-control"
                value={newFolderName}
                onChange={(e) => setNewFolderName(e.target.value)}
                placeholder="Nom du dossier"
              />
            </div>
          </KeyrosModal>
        </div>
        <UploadingProgressBar
          uploadProgress={uploadProgress}
          uploadState={uploadState}
        ></UploadingProgressBar>
      </div>
    </div>
  );
};
export default MediaCenter;
