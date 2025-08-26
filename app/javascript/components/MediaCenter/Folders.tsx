import React from "react";
import {
  DocumentItem,
  DragHandlers,
  GetDragHandlersParams,
} from "../../types/Document";
import { getFolderItems } from "../../utils";

type FolderListProps = {
  currentFolder: DocumentItem | null;
  isRootFolder: boolean;
  parentFolder: DocumentItem;
  folders: {
    name: string;
    target: DocumentItem;
    isParent: boolean;
  }[];
  goToParentFolder: () => void;
  handleFolderClick: (folder: DocumentItem) => void;
  getDragHandlers: (params: GetDragHandlersParams) => DragHandlers;
  handleDrop: (
    target: DocumentItem,
    e: React.DragEvent<HTMLElement>
  ) => void | Promise<void>;
  addHoverClass: (e: React.DragEvent<HTMLElement>) => void;
  removeHoverClass: (e: React.DragEvent<HTMLElement>) => void;
};

export const FolderList: React.FC<FolderListProps> = ({
  currentFolder,
  isRootFolder,
  parentFolder,
  goToParentFolder,
  handleFolderClick,
  getDragHandlers,
  handleDrop,
  addHoverClass,
  removeHoverClass,
}) => {
  const folderItems = getFolderItems(currentFolder, isRootFolder, parentFolder);

  return (
    <>
      <div className="folder-list">
        {folderItems.map(({ name, target, isParent }) => (
          <div
            key={name}
            className={`folder-item ${
              isParent ? "parent-folder" : "normal-folder"
            }`}
            onClick={() =>
              isParent ? goToParentFolder() : handleFolderClick(target)
            
            }
            {...getDragHandlers({
              isParent,
              target,
              handleDrop,
              addHoverClass,
              removeHoverClass,
            })}
          >
            <div className="folder-content">
              <i
                className={`fas fa-folder ${isParent ? "parent-icon" : ""}`}
              ></i>
              <span className="folder-name">{name}</span>

              {isParent && <i className="fas fa-arrow-left parent-arrow"></i>}
            </div>
          </div>
        ))}
      </div>
    </>
  );
};
