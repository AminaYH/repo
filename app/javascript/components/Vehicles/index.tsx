import React from "react";
import { TabularDataWithUpdate, locationCell } from "../Tables";
import useCurrentUser from "../Users/CurrentUser";
import { CreateVehicleForm, EmptyVehicle } from "./CreateVehicleForm";

export interface Vehicle {
  id: number | undefined;
  name: string | undefined;
  fuel: string | undefined;
  range: number | undefined;
  hazardLimitation: object | undefined;
  plateNumber: string | undefined;
  passengers: number | undefined;
  licenseRequired: string | undefined;
  location: object | undefined;
  comment: string | undefined;
}

const Vehicles = () => {
  const currentUser = useCurrentUser();
  const isAdmin = currentUser?.isAdmin || false;

  const columns = [
    {
      field: "name",
      editable: isAdmin,
      headerName: "Désignation",
      flex: 2,
      minWidth: 150,
    },
    {
      field: "plateNumber",
      editable: isAdmin,
      headerName: "Immatriculation",
      minWidth: 120,
    },
    {
      field: "passengers",
      editable: isAdmin,
      headerName: "Passagers",
      minWidth: 50,
    },
    {
      field: "fuel",
      editable: isAdmin,
      headerName: "Carburant",
      minWidth: 100,
    },
    {
      field: "licenseRequired",
      editable: isAdmin,
      headerName: "Permis",
      minWidth: 100,
    },
    {
      field: "range",
      editable: isAdmin,
      headerName: "Autonomie",
      minWidth: 70,
    },
    locationCell(isAdmin, false),
    {
      field: "hazardLimitation",
      editable: isAdmin,
      headerName: "Limite de hauteur d'eau (cm)",
      minWidth: 70,
    },
    {
      field: "comment",
      editable: isAdmin,
      headerName: "Commentaire",
      flex: 3,
      minWidth: 200,
    },
  ];

  return (
    <TabularDataWithUpdate
      collectionEndpoint={"vehicles"}
      columns={columns}
      title={"Véhicules"}
      entityName={{ one: "véhicule", many: "véhicules" }}
      entityLabel={(data) => `${data["vehicleType"]} ${data["identifier"]}`}
      csvMappings={undefined}
      createForm={
        <CreateVehicleForm initialValues={EmptyVehicle}></CreateVehicleForm>
      }
    ></TabularDataWithUpdate>
  );
};

export default Vehicles;
