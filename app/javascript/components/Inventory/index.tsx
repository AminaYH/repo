import React from "react";
import { TabularDataWithUpdate, locationCell } from "../Tables";
import AssetTypeEditor from "./AssetTypeEditor";
import useCurrentUser from "../Users/CurrentUser";
import { CreateAssetForm, EmptyAsset } from "./CreateAssetForm";
import { suppressReservedKeys } from "../Utils";
import { Mapping } from "../../types/Csv";

export interface Asset {
  id: number | undefined;
  assetType: string | undefined;
  identifier: string | undefined;
  timeEfficient: number | undefined;
  hazardLimitation: object | undefined;
  location: object | undefined;
  comment: string | undefined;
}

const Inventory = () => {
  const organisationId = location.search.substring(5);
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;

  const columns = [
    {
      field: "assetType",
      editable: isAdmin,
      headerName: "Type de matériel",
      flex: 4,
      suppressKeyboardEvent: suppressReservedKeys,
      cellEditor: AssetTypeEditor,
      cellEditorPopup: true,
      minWidth: 120,
    },
    {
      field: "identifier",
      editable: isAdmin,
      headerName: "Identifiant",
      flex: 3,
      minWidth: 90,
    },
    locationCell(
      isAdmin,
      "/assets/locations.json" +
        (organisationId ? "?oid=" + organisationId : "")
    ),
    // {
    //   field: "timeEfficient",
    //   editable: isAdmin,
    //   headerName: "Autonomie",
    //   flex: 2,
    //   minWidth: 80,
    // },
    {
      field: "hazardLimitation",
      editable: isAdmin,
      headerName: "Limite de hauteur d'eau",
      flex: 2,
      minWidth: 80,
    },
    {
      field: "comment",
      editable: isAdmin,
      headerName: "Commentaire",
      flex: 3,
      minWidth: 100,
    },
  ];
  const mappings = [
    { column: "", label: "Ne pas importer", known_token: [], format: "" },
    {
      column: "assetType",
      label: "Type d'équipement",
      known_token: ["type", "categorie"],
      format: "",
    },
    {
      column: "identifier",
      label: "Identification",
      known_token: [
        "numero de serie",
        "immatriculation",
        "identifiant",
        "reference",
        "code",
      ],
      format: "",
    },
    {
      column: "location",
      label: "Localisation",
      known_token: [
        "localisation",
        "location",
        "adresse",
        "address",
        "stockage",
        "depot",
        "emplacement",
        "lieu",
        "position",
        "site",
        "endroit",
        "place",
      ],
      format: "",
    },
    {
      column: "comment",
      label: "Commentaires",
      known_token: [
        "commentaire",
        "specificite",
        "specificites",
        "comments",
        "comment",
        "notes",
      ],
      format: "",
    },
  ] as Mapping[];

  return (
    <TabularDataWithUpdate
      collectionEndpoint={"assets"}
      columns={columns}
      title={"Inventaire"}
      entityName={{ one: "équipement", many: "équipements", new: "Nouvel" }}
      entityLabel={(data) => `${data["assetType"]} ${data["identifier"]}`}
      csvMappings={mappings}
      createForm={
        <CreateAssetForm
          initialValues={EmptyAsset}
          afterCreate={undefined}
        ></CreateAssetForm>
      }
    ></TabularDataWithUpdate>
  );
};

export default Inventory;
