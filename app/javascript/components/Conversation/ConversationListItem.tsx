import React from "react";

import type { ConversationType } from "../../types";
import { formatVisibility, formatDate } from "../../utils";

const ConversationListItem = ({
  conversation,
  handleSelectConversation,
}: {
  conversation: ConversationType;
  handleSelectConversation: (conversationId: ConversationType) => void;
}) => {
  return (
    <div
      className="custom-conversation-list-item-container"
      onClick={() => handleSelectConversation(conversation)}
    >
      <div className="custom-conversation-list-item-text-container">
        <div className="custom-conversation-list-item-title-container">
          <span className="custom-conversation-list-item-title">
            {conversation?.context
              ? conversation.context.title
              : "Conversation"}
          </span>
          <span className="custom-conversation-list-item-title-visibility">
            {`(${formatVisibility(
              conversation.visibility,
              conversation.crisisCell?.name
            )})`}
          </span>
        </div>

        {conversation.lastMessage?.content && (
          <div className="custom-conversation-list-item-last-message-text">
            {conversation.lastMessage.content}
          </div>
        )}
      </div>
      {conversation.lastMessage?.createdAt && (
        <div className="custom-conversation-list-item-last-message-date">
          {formatDate(conversation.lastMessage.createdAt, true)}
        </div>
      )}
      <div className="custom-conversation-list-item-button">
        <i className="fas fa-chevron-right" />
      </div>
    </div>
  );
};

export default ConversationListItem;
