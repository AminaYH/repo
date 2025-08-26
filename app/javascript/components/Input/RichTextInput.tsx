import React from "react";
import DOMPurify from "dompurify";

import { useEditor, useEditorState, EditorContent } from "@tiptap/react";
import type { Editor } from "@tiptap/react";
import StarterKit from "@tiptap/starter-kit";
import { Color, TextStyle } from "@tiptap/extension-text-style";
import { Placeholder } from "@tiptap/extensions";

import { TooltipIconButton } from "../Button";
import { TextColorPicker } from "../ColorPicker";

interface RichTextInputProps {
  value: string;
  onChange?: (value: string) => void;
  placeholder?: string;
  readOnly?: boolean;
}

const RichTextInput = ({
  value,
  onChange,
  placeholder,
  readOnly = false,
}: RichTextInputProps) => {
  const extensions = [
    StarterKit,
    TextStyle,
    Color,
    Placeholder.configure({
      placeholder: placeholder,
    }),
  ];

  const editor = useEditor({
    extensions,
    content: value,
    editable: !readOnly,
    onUpdate: ({ editor }) => {
      const html = editor.getHTML();
      const cleanHtml = DOMPurify.sanitize(html);
      if (onChange) {
        onChange(cleanHtml);
      }
    },
    injectCSS: false,
    editorProps: {
      attributes: {
        class: `custom-rich-text-input ${readOnly ? "read-only" : ""}`,
      },
    },
  });
  return (
    <div>
      {!readOnly && <MenuBar editor={editor} />}
      <EditorContent editor={editor} />
    </div>
  );
};

export default RichTextInput;

const MenuBar = ({ editor }: { editor: Editor }) => {
  const editorState = useEditorState({
    editor,
    selector: (ctx) => {
      return {
        isBold: ctx.editor.isActive("bold") ?? false,
        canBold: ctx.editor.can().chain().toggleBold().run() ?? false,
        isItalic: ctx.editor.isActive("italic") ?? false,
        canItalic: ctx.editor.can().chain().toggleItalic().run() ?? false,
        isStrike: ctx.editor.isActive("strike") ?? false,
        canStrike: ctx.editor.can().chain().toggleStrike().run() ?? false,
        isHeading1: ctx.editor.isActive("heading", { level: 1 }) ?? false,
        isHeading2: ctx.editor.isActive("heading", { level: 2 }) ?? false,
        isBulletList: ctx.editor.isActive("bulletList") ?? false,
        isOrderedList: ctx.editor.isActive("orderedList") ?? false,
        isUnderline: ctx.editor.isActive("underline") ?? false,
        canUnderline: ctx.editor.can().chain().toggleUnderline().run() ?? false,
        color: ctx.editor.getAttributes("textStyle").color ?? "#000000",
      };
    },
  });

  return (
    <div className="custom-rich-text-input-button-group-container">
      <div className="custom-rich-text-input-button-group">
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleBold().run()}
          disabled={!editorState.canBold}
          className={`custom-rich-text-input-button ${
            editorState.isBold ? "is-active" : ""
          }`}
          icon={<i className="fas fa-bold"></i>}
          tooltipText="Gras"
        ></TooltipIconButton>
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleItalic().run()}
          disabled={!editorState.canItalic}
          className={`custom-rich-text-input-button ${
            editorState.isItalic ? "is-active" : ""
          }`}
          icon={<i className="fas fa-italic"></i>}
          tooltipText="Italique"
        ></TooltipIconButton>
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleStrike().run()}
          disabled={!editorState.canStrike}
          className={`custom-rich-text-input-button ${
            editorState.isStrike ? "is-active" : ""
          }`}
          icon={<i className="fas fa-strikethrough"></i>}
          tooltipText="Barré"
        ></TooltipIconButton>
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleUnderline().run()}
          disabled={!editorState.canUnderline}
          className={`custom-rich-text-input-button ${
            editorState.isUnderline ? "is-active" : ""
          }`}
          icon={<i className="fas fa-underline"></i>}
          tooltipText="Souligné"
        ></TooltipIconButton>
      </div>
      <div className="custom-rich-text-input-button-group">
        <TextColorPicker
          value={editorState.color}
          onChange={(color) => editor.chain().focus().setColor(color).run()}
        />
      </div>
      <div className="custom-rich-text-input-button-group">
        <TooltipIconButton
          onClick={() =>
            editor.chain().focus().toggleHeading({ level: 1 }).run()
          }
          className={`custom-rich-text-input-button ${
            editorState.isHeading1 ? "is-active" : ""
          }`}
          icon={<div>T1</div>}
          tooltipText="Titre 1"
        ></TooltipIconButton>
        <TooltipIconButton
          onClick={() =>
            editor.chain().focus().toggleHeading({ level: 2 }).run()
          }
          className={`custom-rich-text-input-button ${
            editorState.isHeading2 ? "is-active" : ""
          }`}
          icon={<div>T2</div>}
          tooltipText="Titre 2"
        ></TooltipIconButton>
      </div>
      <div className="custom-rich-text-input-button-group">
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleBulletList().run()}
          className={`custom-rich-text-input-button ${
            editorState.isBulletList ? "is-active" : ""
          }`}
          icon={<i className="fas fa-list"></i>}
          tooltipText="Liste à puces"
        ></TooltipIconButton>
        <TooltipIconButton
          onClick={() => editor.chain().focus().toggleOrderedList().run()}
          className={`custom-rich-text-input-button ${
            editorState.isOrderedList ? "is-active" : ""
          }`}
          icon={<i className="fas fa-list-ol"></i>}
          tooltipText="Liste ordonnée"
        ></TooltipIconButton>
      </div>
    </div>
  );
};
