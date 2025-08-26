import React, { useState, useEffect } from "react";
import { useQueryClient } from "@tanstack/react-query";

import { useUserStore } from "../../store";

import { Conversation, ConversationList } from ".";
import { ActionButton } from "../Button";
import CreateConversationModal from "./CreateConversationModal";
import { Toast } from "../Toast";
import { SimpleModal } from "../Modal/";

import {
  useConversations,
  useCreateConversation,
  useDeleteConversation,
} from "../../hooks";

import type { ConversationType, CreateConversationData } from "../../types";
import { formatVisibility } from "../../utils";

const MainCourante = ({ baseUrl }: { baseUrl: string }) => {
  const currentUser = useUserStore((state) => state.user);
  const isAdmin = currentUser?.isAdmin;
  const queryClient = useQueryClient();

  const [selectedConversation, setSelectedConversation] =
    useState<ConversationType | null>(null);

  const [openConversationPanel, setOpenConversationPanel] =
    useState<boolean>(false);

  const [openCreateConversationModal, setOpenCreateConversationModal] =
    useState<boolean>(false);

  const [conversationToDelete, setConversationToDelete] = useState<
    number | null
  >(null);
  const [
    openDeleteConversationConfirmationModal,
    setOpenDeleteConversationConfirmationModal,
  ] = useState<boolean>(false);

  const { data: conversations, isLoading } = useConversations(baseUrl);
  const { mutate: createConversation } = useCreateConversation();
  const { mutate: deleteConversation } = useDeleteConversation();

  const handleSelectConversation = (conversation: ConversationType) => {
    setSelectedConversation(conversation);
    setOpenConversationPanel(true);
  };

  const handleCreateConversation = (
    conversationData: CreateConversationData
  ) => {
    createConversation(
      {
        baseUrl,
        contextDataToCreate: conversationData,
      },
      {
        onSuccess: (newConversation) => {
          Toast.success({ title: <p>Conversation créée avec succès</p> });
          queryClient.invalidateQueries({
            queryKey: ["conversations", baseUrl],
          });
          setSelectedConversation(newConversation);
          setOpenConversationPanel(true);
        },
        onError: () => {
          console.log("Error creating conversation");
        },
      }
    );
    setOpenCreateConversationModal(false);
  };

  const handleDeleteConversation = () => {
    deleteConversation(
      {
        baseUrl: baseUrl as string,
        conversationId: conversationToDelete as number,
      },
      {
        onSuccess: () => {
          setOpenDeleteConversationConfirmationModal(false);
          handleCloseConversationPanel();
          Toast.success({ title: <p>Conversation supprimée avec succès</p> });
        },
        onError: () => {
          console.log("error deleting conversation");
          setOpenDeleteConversationConfirmationModal(false);
        },
      }
    );
  };

  const handleCloseConversationPanel = () => {
    queryClient.invalidateQueries({
      queryKey: ["conversations", baseUrl],
    });
    setOpenConversationPanel(false);
  };

  const handleOpenDeleteConversationConfirmationModal = (id: number) => {
    setConversationToDelete(id);
    setOpenDeleteConversationConfirmationModal(true);
  };

  useEffect(() => {
    handleCloseConversationPanel();
  }, [baseUrl]);

  return (
    <div className="custom-conversations-container">
      <div
        className={`custom-conversations-panels ${
          openConversationPanel ? "show-second-panel" : ""
        }`}
      >
        <div className="custom-conversations-panel">
          <>
            <ConversationList
              conversations={conversations}
              isLoading={isLoading}
              handleSelectConversation={handleSelectConversation}
            />
            {isAdmin && (
              <ActionButton
                text="Ajouter une conversation"
                icon={<i className="fas fa-plus" />}
                onClick={() => setOpenCreateConversationModal(true)}
              />
            )}
            {openCreateConversationModal && (
              <CreateConversationModal
                onSubmit={handleCreateConversation}
                onClose={() => setOpenCreateConversationModal(false)}
              />
            )}
          </>
        </div>

        <div className="custom-conversations-panel">
          {isAdmin && (
            <button
              className="custom-message-delete-button"
              onClick={() =>
                handleOpenDeleteConversationConfirmationModal(
                  selectedConversation?.id as number
                )
              }
            >
              ×
            </button>
          )}

          <div className="custom-conversations-panel-conversation-header">
            <button
              className="custom-conversations-panel-conversation-back-button"
              onClick={handleCloseConversationPanel}
            >
              <i className="fas fa-chevron-left" />
            </button>
            <div className="custom-conversations-panel-conversation-title-container">
              <span className="custom-conversations-panel-conversation-title">
                {selectedConversation?.context
                  ? selectedConversation?.context.title
                  : "Conversation"}
              </span>
              <span className="custom-conversations-panel-conversation-title-visibility">
                {`(${formatVisibility(
                  selectedConversation?.visibility,
                  selectedConversation?.crisisCell?.name
                )})`}
              </span>
            </div>
          </div>
          <Conversation
            baseUrl={
              selectedConversation?.id
                ? `${baseUrl}/conversations/${selectedConversation?.id}`
                : undefined
            }
          />
        </div>
      </div>
      {openDeleteConversationConfirmationModal && (
        <SimpleModal
          title="Supprimer"
          onClose={() => setOpenDeleteConversationConfirmationModal(false)}
          onValidate={handleDeleteConversation}
          hasActionButtons={true}
        >
          Êtes-vous sûr de vouloir supprimer cette conversation ?<br />
          Supprimer la conversation supprimera les messages associés.
        </SimpleModal>
      )}
    </div>
  );
};

export default MainCourante;
