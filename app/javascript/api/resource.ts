import { Resources } from "../types/Map";
import { fetchHandler } from "../utils";
export const fetchResourceData = async (): Promise<Resources> => {
  const [vehiclesRes, assetsRes, sheltersRes, imagesRes] = await Promise.all([
    fetchHandler("/vehicles.json"),
    fetchHandler("/assets.json"),
    fetchHandler("/shelters.json"),
    fetchHandler("/placemark.json"),
  ]);

  return {
    vehicles: vehiclesRes,
    assets: assetsRes,
    shelters: sheltersRes,
    images: imagesRes,
  };
};
