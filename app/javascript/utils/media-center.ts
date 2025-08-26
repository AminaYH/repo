import {
  DocumentItem,
  GetDragHandlersParams,
  DragHandlers,
} from "../types/Document";

export const addHoverClass = (e: React.DragEvent<HTMLElement>) =>
  e.currentTarget.classList.add("hovered-item");
export const removeHoverClass = (e: React.DragEvent<HTMLElement>) =>
  e.currentTarget.classList.remove("hovered-item");
export const getFilesToShow = (
  root: DocumentItem,
  current: DocumentItem,
  filter: string,
  getAll: any
) =>
  filter
    ? getAll(root).filter((i: DocumentItem) =>
        i.name.toLowerCase().includes(filter.toLowerCase())
      )
    : current?.children?.filter(
        (i: DocumentItem) =>
          i.type === "file" &&
          i.name.toLowerCase().includes(filter.toLowerCase())
      ) || [];

export const getFolderItems = (
  currentFolder: DocumentItem | null,
  isRootFolder: boolean,
  parentFolder: DocumentItem
): { name: string; target: DocumentItem; isParent: boolean }[] => {
  const parent = !isRootFolder
    ? [{ name: "...", target: parentFolder, isParent: true }]
    : [];

  const children =
    currentFolder?.children
      ?.filter((i) => i.type === "folder")
      .map((i) => ({
        ...i,
        target: i,
        isParent: false,
      })) || [];

  return [...parent, ...children];
};

export const getDragHandlers = ({
  isParent,
  target,
  handleDrop,
  addHoverClass,
  removeHoverClass,
}: GetDragHandlersParams): DragHandlers => ({
  onDragOver: (e: React.DragEvent<HTMLElement>) => {
    const isSystemFile = e.dataTransfer.types.includes("Files");
    if (!isSystemFile) {
      e.preventDefault();
      addHoverClass(e);
    }
  },
  onDrop: (e: React.DragEvent<HTMLElement>) => {
    if (e.dataTransfer.types.includes("Files")) {
      e.preventDefault();
      e.stopPropagation();
      removeHoverClass(e);
      return;
    }
    removeHoverClass(e);
    handleDrop(target, e);
  },
  onDragLeave: (e: React.DragEvent<HTMLElement>) => {
    removeHoverClass(e);
  },
  onDragEnter: (e: React.DragEvent<HTMLElement>) => {
    if (!e.dataTransfer.types.includes("Files") && isParent) {
      addHoverClass(e);
    }
  },
});
export const getAllFiles = (folder: DocumentItem): DocumentItem[] => {
  let results: DocumentItem[] = [];

  if (!folder || !folder.children) return results;

  for (const item of folder.children) {
    if (item.type === "file") {
      results.push(item);
    } else if (item.type === "folder") {
      results = results.concat(getAllFiles(item));
    }
  }
  return results;
};

export const getNewPath = (folder: DocumentItem): string => folder.path;
