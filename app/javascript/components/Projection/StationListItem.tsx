import React from "react";

import { Select } from "../Select";
import type { ScenarioWithStation } from "../../types";

const StationListItem = ({
  selectedScenarioId,
  scenarios,
  onChange,
  label,
}: {
  selectedScenarioId: number | undefined;
  scenarios: ScenarioWithStation[];
  onChange: (event: React.ChangeEvent<HTMLSelectElement>) => void;
  label: string;
}) => {
  return (
    <li>
      <span className="station-list-item-label">{label}</span>
      <div className="station-list-item-reference">
        <Select
          value={`${selectedScenarioId}`}
          onChange={onChange}
          options={[
            { value: "", label: "Pas de référence" },
            ...scenarios.map((scenario) => ({
              value: `${scenario.id}`,
              label: `${scenario.height}m`,
            })),
          ]}
          selectClassName="station-list-item-reference-select"
        />
      </div>
    </li>
  );
};

export default StationListItem;
