import React, { forwardRef, useImperativeHandle, useRef, Ref } from "react";
import { FileUploader } from "../ReactHookForms/FileUploader";

export interface FileInputProps {
  afterUpload: (data: {
    id: number | string;
    name: string;
    url: string;
  }) => void;
  [key: string]: any;
}

const FileInput = forwardRef<any, FileInputProps>((props, ref) => {
  const { afterUpload, ...rest } = props;
  const inputRef = useRef<HTMLInputElement>(null);

  useImperativeHandle(ref, () => ({
    click: () => inputRef.current?.click(),
  }));

  return (
    <div style={{ display: "none" }}>
      <FileUploader
        inputRef={inputRef}
        afterUpload={afterUpload}
        path="/action_plan_documents"
        {...rest}
      />
    </div>
  );
});

export default FileInput;
