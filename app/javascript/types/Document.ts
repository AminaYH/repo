export type DocumentItem = {
  id?: number;
  name: string;
  type: "file" | "folder";
  path: string;
  url?: string;
  previewUrl?: string;
  children?: DocumentItem[];
};
export type GetDragHandlersParams = {
  isParent: boolean;
  target: DocumentItem;
  handleDrop: (
    target: DocumentItem,
    e: React.DragEvent<HTMLElement>
  ) => void | Promise<void>;
  addHoverClass: (e: React.DragEvent<HTMLElement>) => void;
  removeHoverClass: (e: React.DragEvent<HTMLElement>) => void;
};

export type DragHandlers = {
  onDragOver: (e: React.DragEvent<HTMLElement>) => void;
  onDrop: (e: React.DragEvent<HTMLElement>) => void;
  onDragLeave: (e: React.DragEvent<HTMLElement>) => void;
  onDragEnter: (e: React.DragEvent<HTMLElement>) => void;
};
export type DropzoneUploaderProps = {
  onDrop: (acceptedFiles: File[]) => void;
};
export type FileListProps = {
  files: DocumentItem[];
  setDraggedItem: (item: DocumentItem) => void;
  setClickedItem: (item: DocumentItem) => void;
  handlePdfClick: (url: string) => void;
  isAdmin: boolean;
  rootFolder: DocumentItem | undefined;
  handleDelete: (item: DocumentItem) => void;
  renderNestedItems: (
    item: DocumentItem | undefined,
    level?: number
  ) => React.ReactNode;
  isMoving: boolean;
};
export type ItemDropdownProps = {
  item: DocumentItem;
  isAdmin: boolean;
  rootFolder: DocumentItem | undefined;
  handleDelete: (item: DocumentItem) => void;
  renderNestedItems: (
    item: DocumentItem | undefined,
    level?: number
  ) => React.ReactNode;
  handlePdfClick: (url: string) => void;
  isMoving: boolean;
};
export type Props = {
  rootFolder: DocumentItem | undefined;
  isRootFolder: boolean;
  breadcrumbPath: DocumentItem[];
  handleBreadcrumbClick: (index: number) => void;
  handleDrop: (
    folder: DocumentItem,
    event: React.DragEvent<HTMLElement>
  ) => void | Promise<void>;
  getDragHandlers: any;
  addHoverClass: (event: React.DragEvent<HTMLElement>) => void;
  removeHoverClass: (event: React.DragEvent<HTMLElement>) => void;
};
export type ProgressBarProps = {
  uploadProgress: number;
  uploadState: string | "idle";
};

export interface DropzoneOverlayFilesProps {
  isHovered: boolean;
  setIsHovered: (value: boolean) => void;
  handleFileUpload: (files: File[]) => void;
}
