import React, {
  useRef,
  useEffect,
  useState,
  ChangeEvent,
  KeyboardEvent,
} from "react";
import { useUserStore } from "../../store";

import { ValidateButton } from "../Button";
import { SimpleModal } from "../Modal/";
import { Message } from "../Message";
import { Toast } from "../Toast";

import { useMessages, useCreateMessage, useDeleteMessage } from "../../hooks";
import type { MessageType } from "../../types";
import { groupMessagesByDate } from "../../utils";

const Conversation = ({ baseUrl }: { baseUrl: string | undefined }) => {
  const currentUser = useUserStore((state) => state.user);
  const isAdmin = currentUser?.isAdmin;
  const { data: stakeMessages } = useMessages(baseUrl);
  const { mutate: createMessage } = useCreateMessage();
  const { mutate: deleteMessage } = useDeleteMessage();

  const messageListRef = useRef<HTMLDivElement | null>(null);

  const [messages, setMessages] = useState<MessageType[]>([]);
  const [newMessage, setNewMessage] = useState<string>("");
  const [messageToDelete, setMessageToDelete] = useState<number | null>(null);
  const [
    openDeleteMessageConfirmationModal,
    setOpenDeleteMessageConfirmationModal,
  ] = useState<boolean>(false);

  const grouped = groupMessagesByDate(messages);

  useEffect(() => {
    setMessages(stakeMessages ? stakeMessages : []);
  }, [stakeMessages]);

  const handleAddMessage = () => {
    const trimmed = newMessage.trim();
    if (trimmed === "") return;

    createMessage(
      {
        baseUrl: baseUrl as string,
        createMessageData: {
          content: trimmed,
        },
      },
      {
        onSuccess: (newMessage) => {
          setMessages((prevMessages) => [...prevMessages, newMessage]);
          setNewMessage("");
        },
        onError: () => {
          console.log("error creating message");
        },
      }
    );
  };

  const handleChange = (e: ChangeEvent<HTMLTextAreaElement>) => {
    setNewMessage(e.target.value);
  };

  const handleKeyDown = (e: KeyboardEvent<HTMLTextAreaElement>) => {
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault();
      handleAddMessage();
    }
  };

  const handleDeleteMessage = () => {
    deleteMessage(
      {
        baseUrl: baseUrl as string,
        messageId: messageToDelete as number,
      },
      {
        onSuccess: () => {
          setMessages(
            messages.filter((message) => message.id !== messageToDelete)
          );
          setOpenDeleteMessageConfirmationModal(false);
          setMessageToDelete(null);
          Toast.success({ title: <p>Message supprimé avec succès</p> });
        },
        onError: () => {
          console.log("error deleting message");
          setOpenDeleteMessageConfirmationModal(false);
          setMessageToDelete(null);
        },
      }
    );
  };

  const handleOpenConfirmationModal = (id: number) => {
    setMessageToDelete(id);
    setOpenDeleteMessageConfirmationModal(true);
  };

  useEffect(() => {
    if (messageListRef.current) {
      messageListRef.current.scrollTop = messageListRef.current.scrollHeight;
    }
  }, [messages]);

  return (
    <div className="custom-conversation-container">
      <div className="custom-conversation-messageList" ref={messageListRef}>
        {grouped && grouped.length > 0 ? (
          grouped.map((group) => (
            <div key={group.label} className="custom-conversation-group">
              <div className="custom-conversation-group-label">
                {group.label}
              </div>
              {group.messages.map((message) => {
                return (
                  <Message
                    key={message.id}
                    message={message}
                    handleDelete={() => handleOpenConfirmationModal(message.id)}
                  />
                );
              })}
            </div>
          ))
        ) : (
          <div className="custom-conversation-empty">Pas de messages</div>
        )}
      </div>

      {isAdmin && (
        <div className="custom-conversation-inputRow">
          <textarea
            className="custom-conversation-input"
            value={newMessage}
            onChange={handleChange}
            onKeyDown={handleKeyDown}
            placeholder="Ajouter un message..."
            rows={1}
          />
          <ValidateButton
            icon={<i className="fas fa-paper-plane" />}
            onValidate={handleAddMessage}
            disabled={newMessage.trim() === ""}
          />
        </div>
      )}

      {openDeleteMessageConfirmationModal && (
        <SimpleModal
          title="Supprimer"
          onClose={() => setOpenDeleteMessageConfirmationModal(false)}
          onValidate={handleDeleteMessage}
          hasActionButtons={true}
        >
          Êtes-vous sûr de vouloir supprimer ce message ?
        </SimpleModal>
      )}
    </div>
  );
};

export default Conversation;
