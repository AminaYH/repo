import axios from "axios";
import { useField } from "formik";
import React, { useEffect, useState } from "react";
import AsyncCreatableSelect from "react-select/async-creatable";
import { Contact } from "../Directory";
import {
  CreateContactForm,
  EmptyContact,
} from "../Directory/CreateContactForm";
import { organisationAugmentedUrl } from "../../utils";

interface SelectedContact {
  value: number;
  label: JSX.Element;
}

const ContactSearch = ({ ...props }) => {
  const [field, meta, helpers] = useField(props.name);
  const { value } = meta;
  const { setValue } = helpers;
  const [creating, setCreating] = useState(false);

  const [selectedContact, setSelectedContact] = useState<SelectedContact>();
  const [newContact, setNewContact] = useState<Contact>(EmptyContact);

  useEffect(() => {
    if (value)
      if (typeof value === "number")
        axios
          .get(`/contacts/${value}.json`)
          .then(({ data }) => {
            setSelectedContact(buildContactResult(data));
          })
          .catch((err) => {
            console.error(err);
          });
      else setSelectedContact(buildContactResult(value));
  }, [value]);

  useEffect(() => {}, [value]);

  const buildContactResult = (contact) => {
    return {
      ...contact,
      value: contact?.id,
      editable: true,
      label: contact && (
        <div>
          <b>
            {contact.firstName} {contact.lastName}
          </b>
          <br />
          <i>{contact.title}</i>
        </div>
      ),
    };
  };

  const searchContact = (inputValue) => {
    if (inputValue.length < 3) {
      return Promise.resolve([]);
    }
    return axios
      .get(organisationAugmentedUrl("/contacts/search.json?q=" + inputValue))
      .then(({ data }) => {
        return data.map(buildContactResult);
      })
      .catch((err) => {
        console.error(err);
      });
  };

  const handleCreate = (inputValue: string) => {
    setCreating(true);
    [newContact.firstName, newContact.lastName, newContact.title] =
      inputValue.split(" ");

    setNewContact({ ...newContact });
  };

  const onCreateContact = (contact) => {
    setCreating(false);
    contact.editable = true;
    setNewContact(EmptyContact);
    setSelectedContact(buildContactResult(contact));
    setValue(contact);
  };

  return (
    <>
      {!creating ? (
        <AsyncCreatableSelect
          name={field.name}
          onChange={(contact) => {
            if (contact == null) return;
            setValue(contact);
            setSelectedContact(contact);
          }}
          placeholder="Rechercher ..."
          noOptionsMessage={({ inputValue }) =>
            inputValue.length
              ? "Aucune entrée correspondante"
              : "Commencer à taper pour rechercher dans le répertoire"
          }
          onCreateOption={handleCreate}
          formatCreateLabel={(value) => (
            <span>
              Nouveau contact: "<b>{value}</b>"
            </span>
          )}
          loadingMessage={() => "Chargement ..."}
          cacheOptions
          loadOptions={searchContact}
          styles={{ menu: (provided) => ({ ...provided, position: "sticky" }) }}
          value={selectedContact}
        />
      ) : (
        <CreateContactForm
          initialValues={newContact}
          afterCreate={onCreateContact}
        ></CreateContactForm>
      )}
    </>
  );
};
export default ContactSearch;
