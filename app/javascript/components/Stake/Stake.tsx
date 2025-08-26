import React from "react";
import StakeConfig from "./StakeConfig";
import StakePanel from "./StakePanel";
import { MapLayerAbstraction } from "../../types";

const Stake = ({ layers }: { layers: MapLayerAbstraction[] }) => {
  return (
    <>
      <StakePanel layers={layers} />
      <StakeConfig />
    </>
  );
};

export default Stake;
