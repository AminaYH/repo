import Color from "color";
import React from "react";

interface forecastTimeIntervalsProps {
  currentForecast: any;
  index?: number | null;
  delay?: number | string | null;
}

interface ForecastInterval {
  color: string;
  textColor: string;
  title: string;
  from: number;
  to: number;
}

const forecastTimeIntervals = ({
  currentForecast,
  index = null,
  delay = null,
}: forecastTimeIntervalsProps): ForecastInterval => {
  let colors = [];
  if (currentForecast?.forecastableModel?.timeIntervals?.length) {
    const { displayIntervals } = currentForecast.forecastableModel;
    if (displayIntervals) {
      displayIntervals.forEach((interval, index) => {
        const color = displayIntervals[index].color;
        const textColor = Color(color).isLight() ? "#000" : "#FFF";
        colors.push({
          color,
          textColor,
          title:
            parseInt(interval.from, 10) === -999
              ? "maintenant"
              : parseInt(interval.to, 10) === 999
                ? `dans plus de ${interval.from} h`
                : `d'ici ${delay}h`,
          ...interval,
          from: parseInt(interval.from, 10),
          to: parseInt(interval.to, 10),
        });
      });
    }

    if (index !== null) {
      return colors[index];
    }
    if (delay !== null && delay !== true) {
      return colors.find(
        (c) => parseInt(c.to, 10) >= parseInt(delay as string, 10),
      );
    }
  }
  // If no index and delay is null,then feature is functionnal.
  return {
    color: "#00FA00",
    textColor: "#000",
    title: "/",
    from: 0,
    to: 0,
  };
};

const forecastTimePill = (interval: ForecastInterval): JSX.Element => (
  <span
    className="badge badge-pill is-functional"
    style={{ color: interval.textColor, backgroundColor: interval.color }}
  >
    {interval.title === "/" ? "Fonctionnel" : interval.title}
  </span>
);

export { forecastTimeIntervals, forecastTimePill };
