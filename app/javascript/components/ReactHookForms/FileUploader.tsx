import axios from "axios";
import React from "react";

interface FileUploaderProps {
  organisation?: string | null;
  publicUpload?: boolean;
  path?: string;
  afterUpload?: (data: { id: number; name: string; url: string }) => void;
  className?: string;
  emptyMessage?: string;
  accept?: string;
  onInvalidFile?: (message: string) => void;
  inputRef?: React.RefObject<HTMLInputElement>;
}

export const FileUploader = ({
  organisation = null,
  publicUpload = false,
  path = "/",
  afterUpload = () => {},
  className = "",
  emptyMessage = "",
  accept = "",
  onInvalidFile = () => {},
  inputRef,
}: FileUploaderProps) => {
  const uploadFile = async (file: File) => {
    const formData = new FormData();
    formData.append("file", file);
    if (publicUpload) formData.append("public", "true");
    if (path) formData.append("path", path);

    const orga = organisation || localStorage.getItem("currentOrg");
    const url = `/organisations${orga ? `/${orga}` : ""}/upload`;

    const { data } = await axios.post(url, formData, {
      headers: {
        "Content-Type": "multipart/form-data",
      },
    });

    return { id: data.id, name: file.name, url: data.url };
  };

  const handleFileChange = async (
    event: React.ChangeEvent<HTMLInputElement>
  ) => {
    const file = event.target.files?.[0];
    if (!file) return;

    if (accept) {
      const acceptedTypes = accept.split(",").map((type) => type.trim());
      const isValid = acceptedTypes.some((type) => {
        if (type === "image/*") return file.type.startsWith("image/");
        return file.type === type;
      });

      if (!isValid) {
        event.target.value = "";
        onInvalidFile?.(`Invalid file type. Allowed types: ${accept}`);
        return;
      }
    }

    try {
      const result = await uploadFile(file);
      afterUpload?.(result);
    } catch (err) {
      console.error("Upload failed", err);
    } finally {
      if (inputRef?.current) {
        inputRef.current.value = "";
      }
    }
  };

  return (
    <div className={className}>
      <label htmlFor="file-upload" className="file-upload-button">
        <i className="fas fa-cloud-upload-alt"></i>
        {emptyMessage && <p className="empty-message">{emptyMessage}</p>}
      </label>
      <input
        type="file"
        id="file-upload"
        ref={inputRef}
        className="file-upload-button"
        accept={accept}
        onChange={handleFileChange}
      />
    </div>
  );
};
