import React, { useState, useMemo } from "react";
import { FormModal } from "../Modal/";
import { Input } from "../Input";
import { Select } from "../Select";
import { DatePicker } from "../DatePicker";

import type { CreateContextData, ContextType } from "../../types";

const CreateContextModal = ({
  onClose,
  onSubmit,
}: {
  onClose: () => void;
  onSubmit: (newContextData: CreateContextData) => void;
}) => {
  const [form, setForm] = useState({
    title: "",
    contextType: "project" as ContextType,
    startDate: new Date(),
    endDate: null,
  });

  const handleChange = (field: string, value: string | Date | null) => {
    setForm((prev) => ({ ...prev, [field]: value }));
  };

  const handleSubmit = () => {
    const rawOganisationIdFromLocalStorage = localStorage.getItem("currentOrg");
    const organisationId = rawOganisationIdFromLocalStorage
      ? parseInt(rawOganisationIdFromLocalStorage)
      : null;
    if (!organisationId) {
      return;
    }
    onSubmit({ ...form, organisationId });
  };

  const isValidForm = useMemo(() => {
    return form.title.trim() !== "" && form.contextType && form.startDate;
  }, [form]);

  return (
    <FormModal
      id="create-context-modal"
      title="Créer un contexte"
      onClose={onClose}
      onSubmit={handleSubmit}
      disableValidation={!isValidForm}
    >
      <div style={{ width: "400px" }}>
        <Select
          label="Type *"
          value={form.contextType}
          onChange={(e) => handleChange("contextType", e.target.value)}
          options={[
            {
              value: "project",
              label: "Routine",
            },
            {
              value: "event",
              label: "Crise",
            },
          ]}
        />
        <Input
          label="Titre *"
          value={form.title}
          onChange={(e) => handleChange("title", e.target.value)}
        />
        <DatePicker
          label="Date de début *"
          selectedDate={form.startDate}
          handleChange={(date) => handleChange("startDate", date)}
        />
        <DatePicker
          label="Date de fin"
          selectedDate={form.endDate}
          handleChange={(date) => handleChange("endDate", date)}
          minDate={form.startDate}
        />
      </div>
    </FormModal>
  );
};

export default CreateContextModal;
