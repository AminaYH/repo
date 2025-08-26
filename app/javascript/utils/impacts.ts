import {
  PopulationImpact,
  AreaImpact,
  DiscreteImpact,
  LengthImpact,
  ImpactedFeature,
  Impact,
} from "@/types";

export const calcImpact = (acc: number, cur: AreaImpact) =>
  acc +
  ((cur.h && cur.area) !== undefined
    ? (cur.h > 50 ? cur.h : 25) * parseFloat(cur.area.toString())
    : 0);
export const calcBuildings = (acc: number, cur: DiscreteImpact) =>
  acc + cur.impacted;
export const calcDistance = (acc: number, cur: LengthImpact) =>
  acc + (cur.length !== undefined ? parseFloat(cur.length.toString()) : 0);
export const calcPopulation = (acc: PopulationImpact, cur: ImpactedFeature) => {
  const pop_impact = cur.impact.population;
  acc.population += pop_impact.population;
  acc.children += pop_impact.children;
  acc.elders += pop_impact.elders;
  return acc;
};

export const sortImpacts = (a: ImpactedFeature, b: ImpactedFeature) => {
  if (a.impact.areas && b.impact.areas) {
    const ai =
      a.impact.areas.reduce(calcImpact, 0) ||
      (a.impact.buildings &&
        Object.values(a.impact.buildings).reduce(calcBuildings, 0));
    const bi =
      b.impact.areas.reduce(calcImpact, 0) ||
      (b.impact.buildings &&
        Object.values(b.impact.buildings).reduce(calcBuildings, 0));
    return bi - ai;
  }
  if (a.impact.buildings && b.impact.buildings) {
    const ai = Object.values(a.impact.buildings).reduce(calcBuildings, 0);
    const bi = Object.values(b.impact.buildings).reduce(calcBuildings, 0);
    return bi - ai;
  }
  if (a.impact.lengths && b.impact.lengths) {
    const ai =
      a.impact.lengths.reduce(calcDistance, 0) || a.impact.roads.impacted;
    const bi =
      b.impact.lengths.reduce(calcDistance, 0) || b.impact.roads.impacted;
    return bi - ai;
  }
  return 0;
};

export const compactThreats = (layer_threats: ImpactedFeature[]) => {
  const compacted_threats: { [key: number]: ImpactedFeature } = {};
  layer_threats.forEach((threat) => {
    if (!compacted_threats[threat.id]) compacted_threats[threat.id] = threat;
    else
      compacted_threats[threat.id].impact = mergeImpacts(
        compacted_threats[threat.id].impact,
        threat.impact
      ) as Impact;
  });
  return Object.values(compacted_threats);
};

export const mergeImpacts = (
  impact1: { [key: string]: any },
  impact2: { [key: string]: any }
) => {
  const resultingImpact: { [key: string]: any } = { ...impact1 };
  for (let [k, v] of Object.entries(impact2)) {
    if (!resultingImpact[k]) resultingImpact[k] = v;
    else if (k === "areas")
      for (const height_area of v) {
        let ind = resultingImpact[k].findIndex(
          (a: AreaImpact) => a.h === height_area.h
        );
        if (ind >= 0)
          resultingImpact[k][ind].area =
            parseFloat(resultingImpact[k][ind].area.toString()) +
            parseFloat(height_area.area);
        else resultingImpact[k].push(height_area);
      }
    else if (k === "lengths")
      for (let height_length of v) {
        const ind = resultingImpact[k].findIndex(
          (a: LengthImpact) => a.h === height_length.h
        );
        if (ind >= 0)
          resultingImpact[k][ind].length =
            parseFloat(resultingImpact[k][ind].length.toString()) +
            parseFloat(height_length.length);
        else resultingImpact[k].push(height_length);
      }
    else if (resultingImpact[k] && typeof v !== typeof resultingImpact[k])
      throw Error("Attempt to merge incompatible impacts");
    else if (typeof v === "object")
      resultingImpact[k] = mergeImpacts(resultingImpact[k], v);
    else if (typeof v === "string") resultingImpact[k] += ", " + v;
    else if (typeof v === "number" && k !== "total") resultingImpact[k] += v;
  }
  return resultingImpact;
};
