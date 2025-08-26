import React from "react";
import { TagsRenderer, TagsEditor, TabularDataWithUpdate } from "../Tables";
import useCurrentUser from "../Users/CurrentUser";
import { CreateContactForm, EmptyContact } from "./CreateContactForm";
import { Mapping } from "../../types/Csv";

export interface Contact {
  id: number | undefined;
  title: string | undefined;
  firstName: string | undefined;
  lastName: string | undefined;
  phone: string | undefined;
  altPhone: string | undefined;
  email: string | undefined;
  tags: string[];
  editable: boolean | undefined;
}

const Directory = () => {
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;

  const columns = [
    {
      field: "title",
      editable: isAdmin,
      headerName: "Fonction",
      minWidth: 100,
    },
    {
      field: "firstName",
      editable: isAdmin,
      headerName: "Prénom",
      minWidth: 150,
    },
    { field: "lastName", editable: isAdmin, headerName: "Nom", minWidth: 150 },
    {
      field: "phone",
      editable: isAdmin,
      headerName: "Téléphone",
      minWidth: 150,
    },
    { field: "email", editable: isAdmin, headerName: "Email", minWidth: 150 },
    {
      field: "tags",
      editable: isAdmin,
      headerName: "Tags",
      flex: 2,
      minWidth: 200,
      suppressKeyboardEvent: (params) => {
        if (params.event.keyCode == 13) return true;
      },
      cellRenderer: TagsRenderer,
      cellEditor: TagsEditor,
      cellEditorPopup: true,
    },
    { field: "altPhone", editable: isAdmin, headerName: "Alt. Téléphone" },
  ];

  const mappings = [
    { column: "", label: "Ne pas importer", known_token: [], format: "" },
    {
      column: "title",
      label: "Fonction",
      known_token: [
        "titre",
        "fonction",
        "poste",
        "intitule de poste",
        "company_name",
      ],
      format: "",
    },
    {
      column: "firstName",
      label: "Prénom",
      known_token: ["prenom", "first_name"],
      format: "",
    },
    {
      column: "lastName",
      label: "Nom de famille",
      known_token: ["nom", "last_name"],
      format: "",
    },
    {
      column: "completeName",
      label: "Nom complet",
      known_token: ["nom complet"],
      format: "",
    },
    {
      column: "phone",
      label: "Téléphone principal",
      known_token: ["telephone", "phone"],
      format: "",
    },
    {
      column: "altPhone",
      label: "Téléphone alternatif",
      known_token: ["mobile", "cell phone", "phone1"],
      format: "",
    },
    { column: "email", label: "Email", known_token: ["email"], format: "" },
    {
      column: "stake",
      label: "Adresse ou enjeu associé",
      known_token: [
        "adresse",
        "code postal",
        "commune",
        "ville",
        "etablissement",
        "address",
        "city",
        "county",
        "state",
      ],
      format: "",
      multi: true,
    },
    { column: "tags", label: "Tags", known_token: [], format: "", multi: true },
  ] as Mapping[];

  return (
    <TabularDataWithUpdate
      collectionEndpoint={"contacts"}
      columns={columns}
      title={"Annuaire"}
      entityName={{ one: "contact", many: "contacts" }}
      entityLabel={(c) => `${c["firstName"]} ${c["lastName"]}`}
      csvMappings={mappings}
      createForm={
        <CreateContactForm
          initialValues={EmptyContact}
          afterCreate={undefined}
        ></CreateContactForm>
      }
    ></TabularDataWithUpdate>
  );
};

export default Directory;
