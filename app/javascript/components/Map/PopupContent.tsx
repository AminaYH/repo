import React, { useState, useEffect, useMemo } from "react";
import { FileUploader } from "../ReactHookForms/FileUploader";
import axios from "axios";
import ImageDisplay from "./ImageDisplay";
import { Placemark, PhotosByPlacemark } from "../../types";
import { Root } from "react-dom/client";
import {
  carIcon,
  shelterIcon,
  assetIcon,
  photoMarker,
} from "../../../assets/images/icons";

import { useMapStore } from "../../store";
import { ValidateButton } from "../Button";
import MaplibreGl from "maplibre-gl";
import {
  isSamePlacemark,
  getPhotoDataFromPlacemarks,
  addMarkerWithPhoto,
} from "../../utils/index";
import { Toast } from "../Toast";
interface VehicleComponentProps {
  data: any;
  map: maplibregl.Map;
  onSelectVehicle?: (id: string | number) => void;
}
export function VehicleComponent({
  data,
  onSelectVehicle,
}: VehicleComponentProps) {
  const [expanded, setExpanded] = useState(false);
  const setMapMode = useMapStore((state) => state.setMapMode);
  const setPosMarker = useMapStore((state) => state.setPosMarker);
  const openRouteMode = () => {
    setMapMode("routing");
    const startLat = data.location?.lat;
    const startLng = data.location?.lng;
    const vehicleId = data.id;
    if (onSelectVehicle) {
      onSelectVehicle(vehicleId);
    }
    if (startLat != null && startLng != null) {
      setPosMarker({ lat: startLat, lng: startLng });
    } else {
      alert("Invalid start location coordinates");
    }
  };

  return (
    <div className="poup-content">
      <div className="container">
        <div className="title">
          <img
            src={carIcon}
            className="icon"
            style={{ width: "25px" }}
            alt="Car Icon"
          />
          <div className="resource-name">
            <strong>Véhicule</strong>
          </div>
        </div>
        {!expanded && (
          <div className="paragraph-popup">
            <p>
              <strong>Nom: </strong>
              {data.name}
            </p>
          </div>
        )}
        {expanded && (
          <table className="table-features" style={{ fontSize: "16px" }}>
            <tbody>
              <tr>
                <td>
                  <strong>Immatriculation: </strong>
                </td>
                <td>{data.plateNumber}</td>
              </tr>
              <tr>
                <td>
                  <strong>Autonomie:</strong>
                </td>
                <td>{data.range} km</td>
              </tr>
              <tr>
                <td>
                  <strong>Carburant:</strong>
                </td>
                <td>{data.fuel}</td>
              </tr>
              <tr>
                <td>
                  <strong>Passagers:</strong>
                </td>
                <td>{data.passengers}</td>
              </tr>
              <tr>
                <td>
                  <strong>Adresse:</strong>
                </td>
                <td>{data.location?.label}</td>
              </tr>
            </tbody>
          </table>
        )}
        <div className="links">
          <ValidateButton
            text="Itineraire"
            onValidate={() => {
              openRouteMode();
            }}
          />

          <span
            className="toggle-button"
            onClick={() => setExpanded(!expanded)}
          >
            {expanded ? "Voir moins" : "...Voir plus"}
          </span>
        </div>
      </div>
    </div>
  );
}

export function AssetComponent({ data }: { data: any; map: maplibregl.Map }) {
  const [expanded, setExpanded] = useState(false);

  return (
    <div className="poup-content">
      <div className="container">
        <div className="title">
          <img src={assetIcon} className="icon" alt="asset Icon" />
          <div className="resource-name">
            <strong> Matériel</strong>
          </div>
        </div>

        {!expanded && (
          <div className="paragraph-popup">
            <p>
              <strong>Type: </strong> {data.assetType}
            </p>
          </div>
        )}

        {expanded && (
          <table className="table-features" style={{ fontSize: "16px" }}>
            <tbody>
              <tr>
                <td>
                  <strong>Type:</strong>
                </td>
                <td>{data.assetType}</td>
              </tr>
              {data.identifier && (
                <tr>
                  <td>
                    <strong>Identifiant:</strong>
                  </td>
                  <td> {data.identifier}</td>
                </tr>
              )}
              {data.hazardLimitation && (
                <tr>
                  <td>
                    <strong>Limite aléa:</strong>
                  </td>
                  <td>{data.hazardLimitation}</td>
                </tr>
              )}
              {data.location?.label && (
                <tr>
                  <td>
                    <strong>Adresse:</strong>
                  </td>
                  <td>{data.location.label}</td>
                </tr>
              )}
            </tbody>
          </table>
        )}
        <div className="links">
          <span
            className="toggle-button"
            onClick={() => setExpanded(!expanded)}
          >
            {expanded ? "Voir moins" : "...Voir plus"}
          </span>
        </div>
      </div>
    </div>
  );
}

export function RefugeComponent({ data }: { data: any; map: maplibregl.Map }) {
  const [expanded, setExpanded] = useState(false);

  return (
    <div className="poup-content">
      <div className="container">
        <div className="title">
          <img src={shelterIcon} className="icon" alt="shelter Icon" />
          <div className="resource-name">
            <strong>Lieu refuge</strong>
          </div>
        </div>

        {!expanded && (
          <p className="paragraph-popup">
            <strong>Capacité:</strong> {data.accommodationCapacity}
          </p>
        )}

        {expanded && (
          <table className="table-features" style={{ fontSize: "16px" }}>
            <tbody>
              {data.mealCapacity && (
                <tr>
                  <td>
                    <strong>Capacité des repas:</strong>
                  </td>
                  <td>{data.mealCapacity}</td>
                </tr>
              )}
              {data.facilities && (
                <tr>
                  <td>
                    <strong>Équipements:</strong>
                  </td>
                  <td>
                    <ul className="list">
                      {data.facilities.map((facility: any, idx: number) => (
                        <div key={idx} className="list-item">
                          {facility.name} : {facility.number}
                        </div>
                      ))}
                    </ul>
                  </td>
                </tr>
              )}
              {data.location?.label && (
                <tr>
                  <td>
                    <strong>Adresse:</strong>
                  </td>
                  <td>{data.location.label}</td>
                </tr>
              )}
            </tbody>
          </table>
        )}
        <div className="links">
          <span
            className="toggle-button"
            onClick={() => setExpanded(!expanded)}
          >
            {expanded ? "Voir moins" : "...Voir plus"}
          </span>
        </div>
      </div>
    </div>
  );
}

export const MapUploadComponent = ({
  lat,
  lng,
  photosByPlacemark,
  placemarks,
  setPlacemarks,
  onPhotoUpload,
  onImageClick,
  setPhotosByPlacemark,
  organisationId,
}: {
  lat: number;
  lng: number;
  photosByPlacemark: PhotosByPlacemark;
  placemarks: Placemark[];
  setPlacemarks: React.Dispatch<React.SetStateAction<Placemark[]>>;
  onPhotoUpload: (documentUrl: string) => void;
  onImageClick: () => void;
  setPhotosByPlacemark: React.Dispatch<React.SetStateAction<PhotosByPlacemark>>;
  organisationId: string | undefined;
}) => {
  const url = `/placemark${organisationId ? `?oid=${organisationId}` : ""}`;
  const currentPlacemark = placemarks.find((pm) =>
    isSamePlacemark(pm.latitude, pm.longitude, lat, lng)
  );
  const currentPlacemarkId = currentPlacemark?.id?.toString() ?? "unknown";

  const handlePhotoUpload = (placemarkId: string, documentUrl: string) => {
    const newPhoto = { url: documentUrl, createdAt: new Date().toISOString() };
    setPhotosByPlacemark((prev) => {
      const existing = prev[placemarkId] || [];
      return {
        ...prev,
        [placemarkId]: [...existing, newPhoto],
      };
    });
  };

  const handlePlacemarkUpload = async (
    documentId: number,
    documentUrl: string
  ) => {
    try {
      const form = new FormData();
      form.append("lat", lat.toString());
      form.append("lng", lng.toString());
      form.append("document_id", documentId.toString());
      if (organisationId)
        form.append("organisation_id", organisationId.toString());

      const response = await axios.post(url, form, {
        headers: { "Content-Type": "multipart/form-data" },
      });
      const newPlacemark = response.data;

      if (newPlacemark?.id) {
        setPlacemarks((prev) => {
          const updated = prev.map((pm) =>
            isSamePlacemark(
              pm.latitude,
              pm.longitude,
              newPlacemark.lat,
              newPlacemark.lng
            )
              ? {
                  ...pm,
                  documents: [...pm.documents, ...newPlacemark.documents],
                }
              : pm
          );
          const exists = updated.some((pm) =>
            isSamePlacemark(
              pm.latitude,
              pm.longitude,
              newPlacemark.lat,
              newPlacemark.lng
            )
          );
          return exists ? updated : [...updated, newPlacemark];
        });

        handlePhotoUpload(newPlacemark.id.toString(), documentUrl);

        onPhotoUpload(documentUrl);
      }
    } catch (err) {
      console.error("Upload error:", err);
    }
  };

  const photosFromPlacemarkDocs = useMemo(() => {
    if (!currentPlacemark) return [];
    return getPhotoDataFromPlacemarks([currentPlacemark]);
  }, [currentPlacemark]);

  const combinedPhotos = [
    ...photosFromPlacemarkDocs,
    ...(photosByPlacemark[currentPlacemarkId] || []),
  ];

  const uniqueImages = Array.from(
    new Map(combinedPhotos.map((img) => [img.url, img])).values()
  );
  const handleInvalidFile = (message: string) => {
    return Toast.error({
      title: "Erreur fichier doit être une image (png, jpeg, svg, ...)",
      body: "Veuillez uploader uniquement des fichiers images.",
    });
  };

  return (
    <div
      style={{
        width: uniqueImages.length > 0 ? 300 : 160,
        height: uniqueImages.length > 0 ? 180 : 80,
      }}
    >
      <ImageDisplay onImageClick={onImageClick} images={uniqueImages} />

      <div
        style={{
          position: "relative",
          top: uniqueImages.length > 0 ? 5 : 25,
          marginLeft: uniqueImages.length > 0 ? 80 : 20,
        }}
      >
        <div
          style={{
            position: "absolute",
            left: 100,
            top: 0,
          }}
        >
          <FileUploader
            afterUpload={(data) => {
              const { id, url } = data;
              handlePlacemarkUpload(id, url);
            }}
            emptyMessage=""
            path="/photo_map"
            accept="image/*"
            organisation={organisationId}
            onInvalidFile={handleInvalidFile}
          />
        </div>

        <div style={{ position: "absolute", left: 0, top: 5 }}>
          <p
            style={{
              fontSize: 14,
            }}
          >
            Ajouter photos
          </p>
        </div>
      </div>
    </div>
  );
};
export const addViewToPopUp = (
  placemarks: Placemark[],
  setPlacemarks: React.Dispatch<React.SetStateAction<Placemark[]>>,
  markers: maplibregl.Marker[],
  setMarkers: React.Dispatch<React.SetStateAction<MaplibreGl.Marker[]>>,
  latitude: number,
  longitude: number,
  photosByPlacemark: PhotosByPlacemark,
  setPhotosByPlacemark: React.Dispatch<React.SetStateAction<PhotosByPlacemark>>,
  root: Root,
  map: MaplibreGl.Map,
  popup: MaplibreGl.Popup,
  organisationId: string | undefined
): void => {
  root.render(
    <MapUploadComponent
      lat={latitude}
      lng={longitude}
      photosByPlacemark={photosByPlacemark}
      placemarks={placemarks}
      setPlacemarks={setPlacemarks}
      onPhotoUpload={() => {
        popup.remove();
        addMarkerWithPhoto(
          { lng: longitude, lat: latitude },
          map,
          popup,
          photoMarker,
          setMarkers,
          markers
        );
      }}
      onImageClick={() => {}}
      setPhotosByPlacemark={setPhotosByPlacemark}
      organisationId={organisationId}
    />
  );
};
