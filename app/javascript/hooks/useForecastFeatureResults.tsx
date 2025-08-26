import { useQuery } from "@tanstack/react-query";
import { fetchForecastFeatureResults } from "../api";

import type { Projection, Forecast } from "../types";

const useForecastFeatureResults = (
  id: string,
  selectedProjection: Projection | undefined
) => {
  const forecastId = (selectedProjection as Forecast)?.id;
  const functionalType = (selectedProjection as Forecast)?.forecastableModel
    ?.functionalType;
  const query = useQuery({
    queryKey: ["forecast-feature-results", id, forecastId, functionalType],
    queryFn: () => fetchForecastFeatureResults(id, forecastId, functionalType),
    enabled:
      !!id &&
      !!forecastId &&
      !!functionalType &&
      selectedProjection?.type === "forecast",
    gcTime: 30 * 50 * 1000,
  });
  return query;
};
export default useForecastFeatureResults;
