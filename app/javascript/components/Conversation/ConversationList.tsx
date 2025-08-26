import React from "react";
import ConversationListItem from "./ConversationListItem";

import { Loader } from "../Loader";

import type { ConversationType } from "../../types";

const ConversationList = ({
  conversations,
  isLoading,
  handleSelectConversation,
}: {
  conversations: ConversationType[] | undefined;
  isLoading: boolean;
  handleSelectConversation: (conversation: ConversationType) => void;
}) => {
  const hasConversations = conversations && conversations.length > 0;
  return (
    <div className="custom-conversation-list-container">
      {isLoading ? (
        <div className="custom-conversation-list-loading">
          <Loader />
        </div>
      ) : hasConversations ? (
        <div className="custom-conversation-list-items">
          {conversations?.map((conversation) => (
            <ConversationListItem
              key={conversation.id}
              conversation={conversation}
              handleSelectConversation={handleSelectConversation}
            />
          ))}
        </div>
      ) : (
        <div className="custom-conversation-list-empty">
          Pas de conversations
        </div>
      )}
    </div>
  );
};

export default ConversationList;
