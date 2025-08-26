export interface Placemark {
  id: number;
  latitude: number;
  longitude: number;
  image_url: string | null;
  documents: Document[];
}

export interface Document {
  id: number;
  url: string;
  preview_url: string;
  createdAt: string;
}
export type MapMarkerType = "vehicles" | "assets" | "shelters" | "placemark";

type Photo = { url: string; createdAt: string };

export type PhotosByPlacemark = {
  [placemarkId: string]: Photo[];
};
