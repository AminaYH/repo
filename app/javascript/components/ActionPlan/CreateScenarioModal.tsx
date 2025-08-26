import React, { useState } from "react";
import { SimpleModal } from "../Modal/";
import { Select, ColorSelect } from "../Select";
import { Input } from "../Input";
import { Tabs } from "../Tabs";

import type { Station, ScenarioDataForCreation, Hazard } from "../../types";

const CreateScenarioModal = ({
  organisationId,
  stations,
  hazards,
  onClose,
  onValidate,
}: {
  organisationId: number | undefined;
  stations: Station[];
  hazards: Hazard[];
  onClose: () => void;
  onValidate: (scenario: ScenarioDataForCreation) => void;
}) => {
  const [mode, setMode] = useState<string>("station");
  const [selectedStationId, setSelectedStationId] = useState<string>(
    stations[0].id.toString()
  );
  const [selectedThreshold, setSelectedThreshold] = useState<
    string | undefined
  >();
  const [selectedHazardId, setSelectedHazardId] = useState<
    string | undefined
  >();
  const [scenarioHeight, setScenarioHeight] = useState<string>("0");

  const thresholds = [
    { label: "Jaune", color: "#dddd00", value: "1" },
    { label: "Orange", color: "orange", value: "2" },
    { label: "Rouge", color: "red", value: "3" },
  ];

  const handleValidate = () => {
    const newScenario =
      mode === "station"
        ? {
            organisation_id: organisationId,
            reference_id: Number(selectedStationId),
            reference_type: stations.find(
              (station) => station.id.toString() === selectedStationId
            )?.type,
            reference_level: Number(scenarioHeight),
          }
        : {
            organisation_id: organisationId,
            reference_id: Number(selectedThreshold),
            reference_type: "AlertThreshold",
            // reference_level: Number(selectedThreshold),
            forecastable_model_id: Number(selectedHazardId),
          };
    onValidate(newScenario as ScenarioDataForCreation);
  };

  return (
    <SimpleModal
      title={`Ajouter un scenario`}
      onClose={onClose}
      onValidate={() => handleValidate()}
    >
      <div style={{ width: "400px" }}>
        <Tabs
          tabs={[
            {
              label: "Station",
              content: (
                <>
                  {stations && stations.length > 0 && (
                    <Select
                      label="Selectioner une station"
                      options={stations.map((station) => ({
                        value: station.id.toString(),
                        label: station.name,
                      }))}
                      value={selectedStationId}
                      onChange={(e) => setSelectedStationId(e.target.value)}
                    />
                  )}
                  <div>
                    <Input
                      label="Selectioner une hauteur d'eau (en mètre)"
                      value={scenarioHeight}
                      onChange={(e) => setScenarioHeight(e.target.value)}
                      type="number"
                      unit="m"
                    />
                  </div>
                </>
              ),
            },
            {
              label: "Niveau de vigilance",
              content: (
                <>
                  <Select
                    label="Selectionner l'aléa"
                    options={hazards.map((hazard) => ({
                      value: hazard.id.toString(),
                      label: hazard.name,
                    }))}
                    value={selectedHazardId}
                    onChange={({ currentTarget: { value } }) =>
                      setSelectedHazardId(value)
                    }
                  />
                  <ColorSelect
                    label="Niveau de vigilance"
                    options={thresholds}
                    onChange={(value) => setSelectedThreshold(value)}
                    value={selectedThreshold}
                  />
                </>
              ),
            },
          ]}
          selectedIndex={mode === "station" ? 0 : 1}
          onTabChange={(index) =>
            setMode(index === 0 ? "station" : "threshold")
          }
        />
      </div>
    </SimpleModal>
  );
};

export default CreateScenarioModal;
