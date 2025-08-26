import { useQuery } from "@tanstack/react-query";
import { fetchProjections } from "../api";
import { formatForecast, formatScenario, formatMultiScenario } from "../utils";
import { Hazard } from "@/types";

const useProjections = (hazard: Hazard) => {
  return useQuery({
    queryKey: ["projections", hazard?.id?.toString()],
    queryFn: () => fetchProjections(hazard?.id?.toString()),
    enabled: !!hazard?.id,
    select: (data) => {
      const { forecasts, scenarios } = data;
      const formattedForecasts = forecasts.map((forecast) =>
        formatForecast(forecast, hazard)
      );
      const formattedScenarios = scenarios.map((scenario) =>
        formatScenario(scenario)
      );
      const formattedMultiScenario = formatMultiScenario(formattedScenarios);
      if (formattedMultiScenario) {
        return [...formattedForecasts, formattedMultiScenario];
      }

      return [...formattedForecasts, ...formattedScenarios];
    },
  });
};

export default useProjections;
