import React from "react";

import {
  ChoicesRenderer,
  ChoicesEditor,
  TabularDataWithUpdate,
  locationCell,
} from "../Tables";
import useCurrentUser from "../Users/CurrentUser";
import { CreateShelterForm, EmptyShelter } from "./CreateShelterForm";
import { suppressReservedKeys } from "../Utils";
import FacilitiesEditor from "./FacilitiesEditor";
import FacilitiesRenderer from "./FacilitiesRenderer";

export const SERVICES_CHOICES = [
  "Sécurité",
  "Soins médicaux",
  "Alimentation",
  "Activités pour enfants",
];

const Shelters = () => {
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;

  const columns = [
    locationCell(false),
    {
      field: "accommodationCapacity",
      editable: isAdmin,
      headerName: "Hébergement",
      minWidth: 50,
    },
    {
      field: "mealCapacity",
      editable: isAdmin,
      headerName: "Repas",
      minWidth: 50,
    },
    {
      field: "facilities",
      editable: isAdmin,
      headerName: "Équipements",
      flex: 3,
      minWidth: 200,
      suppressKeyboardEvent: suppressReservedKeys,
      cellRenderer: FacilitiesRenderer,
      cellEditor: FacilitiesEditor,
      cellEditorPopup: true,
      tooltipValueGetter: (p) =>
        p.value
          ? "Équipements: " +
            p.value.map((k) => `${k.number} ${k.name}`).join(", ")
          : undefined,
    },
    {
      field: "services",
      editable: isAdmin,
      headerName: "Services",
      flex: 3,
      minWidth: 200,
      suppressKeyboardEvent: suppressReservedKeys,
      cellRenderer: ChoicesRenderer,
      cellEditor: ChoicesEditor(SERVICES_CHOICES),
      cellEditorPopup: true,
      tooltipValueGetter: (p) =>
        p.value ? "Services: " + p.value.join(", ") : undefined,
    },
    {
      field: "comment",
      editable: isAdmin,
      headerName: "Commentaires",
      flex: 2,
      minWidth: 150,
    },
  ];

  return (
    <TabularDataWithUpdate
      collectionEndpoint={"shelters"}
      columns={columns}
      title={"Lieux de refuge"}
      entityName={{ one: "lieu de refuge", many: "lieux de refuge" }}
      entityLabel={(data) => data["location"]["label"]}
      csvMappings={undefined}
      createForm={
        <CreateShelterForm
          initialValues={EmptyShelter}
          afterCreate={undefined}
        ></CreateShelterForm>
      }
    ></TabularDataWithUpdate>
  );
};

export default Shelters;
