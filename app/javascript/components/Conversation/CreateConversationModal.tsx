import React, { useState, useMemo, useEffect, useRef } from "react";
import { useQueryClient } from "@tanstack/react-query";
import { FormModal } from "../Modal/";
import { Select } from "../Select";
import { CreateContextModal } from "../Context";
import { Toast } from "../Toast";

import { useContexts, useCreateContext, useCrisisCells } from "../../hooks";

import { CreateConversationData, CreateContextData } from "../../types";

const CreateConversationModal = ({
  onSubmit,
  onClose,
}: {
  onSubmit: (newConversationData: CreateConversationData) => void;
  onClose: () => void;
}) => {
  const queryClient = useQueryClient();

  const { data: crisisCells } = useCrisisCells();
  const { data: contexts } = useContexts();
  const { mutate: createContext } = useCreateContext();

  const [openCreateContextPopup, setOpenCreateContextPopup] = useState(false);

  const [form, setForm] = useState({
    contextId: "",
    visibility: "public" as "public" | "private" | "crisis_cell",
    crisisCellId: "",
  });
  const hasSetDefault = useRef(false);

  useEffect(() => {
    if (contexts && contexts.length > 0 && !hasSetDefault.current) {
      setForm((prev) => ({ ...prev, contextId: contexts[0].id.toString() }));
      hasSetDefault.current = true;
    }
  }, [contexts]);

  const handleChange = (field: string, value: string | Date | null) => {
    setForm((prev) => ({ ...prev, [field]: value }));
  };

  const handleCreateContext = (newContextData: CreateContextData) => {
    createContext(newContextData, {
      onSuccess: (newContext) => {
        Toast.success({ title: <p>Contexte créé avec succès</p> });
        queryClient.invalidateQueries({ queryKey: ["contexts"] });
        handleChange("contextId", newContext.id.toString());
      },
      onError: () => {
        console.log("Error creating context");
      },
    });
    setOpenCreateContextPopup(false);
  };

  const handleSubmit = () => {
    onSubmit({
      contextId: parseInt(form.contextId),
      visibility: form.visibility,
      crisisCellId: form.crisisCellId ? parseInt(form.crisisCellId) : null,
    });
  };

  const handleChangeVisibility = (value: string) => {
    if (value.startsWith("crisis-cell-")) {
      handleChange("crisisCellId", value.split("-")[2]);
      handleChange("visibility", "crisis_cell");
      return;
    }

    handleChange("visibility", value);
  };

  const isValidForm = useMemo(() => {
    return form.contextId && form.visibility;
  }, [form]);

  const visibilityOptions = useMemo(() => {
    return [
      { value: "public", label: "Public (toute l'organisation)" },
      { value: "private", label: "Privé (seulement pour moi)" },
      ...(crisisCells
        ? crisisCells.map((cell) => ({
            value: `crisis-cell-${cell.id.toString()}`,
            label: `Cellule : ${cell.name}`,
          }))
        : []),
    ];
  }, [crisisCells]);

  return (
    <>
      <FormModal
        id="create-conversation-modal"
        title="Créer une conversation"
        onClose={onClose}
        onSubmit={handleSubmit}
        disableValidation={!isValidForm}
      >
        <div style={{ width: "400px" }}>
          <Select
            label="Contexte *"
            value={form.contextId}
            options={
              contexts?.map((context) => ({
                value: context.id.toString(),
                label: context.title,
              })) ?? []
            }
            onChange={(e) => handleChange("contextId", e.target.value)}
            additionnalActionButtons={[
              {
                type: "add",
                label: "Créer un contexte",
                onClick: () => setOpenCreateContextPopup(true),
              },
            ]}
          />
          <Select
            label="Visibilité *"
            value={
              form.visibility === "crisis_cell"
                ? `crisis-cell-${form.crisisCellId}`
                : form.visibility
            }
            options={visibilityOptions}
            onChange={(e) => handleChangeVisibility(e.target.value)}
          />
        </div>
      </FormModal>
      {openCreateContextPopup && (
        <CreateContextModal
          onClose={() => setOpenCreateContextPopup(false)}
          onSubmit={(newContextData) => handleCreateContext(newContextData)}
        />
      )}
    </>
  );
};

export default CreateConversationModal;
