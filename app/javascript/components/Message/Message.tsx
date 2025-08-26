import React from "react";

import { useUserStore } from "../../store";

import type { MessageType } from "../../types";
import { formatDate } from "../../utils";

const Message = ({
  message,
  handleDelete,
}: {
  message: MessageType;
  handleDelete: () => void;
}) => {
  const currentUser = useUserStore((state) => state.user);
  const currentUserId = currentUser?.id;

  const isOwn = message.user?.id === currentUserId;
  return (
    <div
      key={message.id}
      className={`custom-message-container ${isOwn ? "own-message" : ""}`}
    >
      {isOwn && (
        <button className="custom-message-delete-button" onClick={handleDelete}>
          ×
        </button>
      )}

      <div className={`custom-message-text`}>
        <strong>{`${isOwn ? "" : `${message.user?.name} : `}`}</strong>
        {message.content}
      </div>
      <div className="custom-message-timestamp">
        {formatDate(message.createdAt)}
      </div>
    </div>
  );
};

export default Message;
