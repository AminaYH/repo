import React from "react";
import { useState, useEffect } from "react";
import { createConsumer, Consumer } from "@rails/actioncable";
import { useProjectionStore } from "../../store";

import { Toast } from "../Toast";
import moment from "moment";

import { useProjections } from "../../hooks";
import { formatForecast } from "../../utils";
import type { Hazard } from "../../types";

const ProjectionUpdateNotifier = ({
  mapId,
  hazard,
}: {
  mapId: string;
  hazard: Hazard;
}) => {
  const selectedProjection = useProjectionStore(
    (state) => state.selectedProjection
  );
  const setSelectedProjection = useProjectionStore(
    (state) => state.setSelectedProjection
  );

  const { refetch: refreshProjections } = useProjections(hazard);
  const [consumer, setConsumer] = useState<Consumer | null>(null);

  useEffect(() => {
    const consumer = createConsumer();
    setConsumer(consumer);

    return () => {
      consumer.disconnect();
    };
  }, []);

  const toastTitle = (forecastBulletin) =>
    forecastBulletin ? `Bulletin mis à jour !` : "Bulletin introuvable";

  const toastText = (forecastBulletin) =>
    forecastBulletin
      ? `${moment(forecastBulletin.issuedAt).utc().format("L HH:mm")} (${
          forecastBulletin?.forecastAlternative?.name
        })`
      : "Bulletin introuvable";

  useEffect(() => {
    if (
      consumer &&
      selectedProjection?.type === "forecast" &&
      selectedProjection?.id
    ) {
      const subscription = consumer.subscriptions.create(
        { channel: "ForecastBulletinChannel" },
        {
          received(data) {
            console.log("received", data);
            Toast.info({
              title: toastTitle(data),
              text: toastText(data),
              timer: 5000,
              showConfirmButton: true,
              confirmButtonText: "Afficher",
            }).then(({ isConfirmed }) => {
              if (isConfirmed) {
                refreshProjections();
                const formattedForecast = formatForecast(data, hazard);
                localStorage.setItem(
                  `${mapId}-projection`,
                  JSON.stringify(formattedForecast)
                );
                setSelectedProjection(formattedForecast);
              }
            });
          },
        }
      );
      return () => {
        subscription.unsubscribe();
      };
    }
  }, [consumer, selectedProjection]);

  return <></>;
};

export default ProjectionUpdateNotifier;
