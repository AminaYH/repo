import React, { useState, useRef, useEffect } from "react";
import moment from "moment";

const RangeSlider = ({
  value,
  max,
  step = 1,
  onChange,
  dateFrom,
}: {
  value: number;
  max: number;
  step?: number;
  onChange: (value: number) => void;
  dateFrom: string;
}) => {
  const [isPlaying, setIsPlaying] = useState(false);
  const valueRef = useRef(value);
  const intervalRef = useRef<NodeJS.Timeout | null>(null);

  useEffect(() => {
    valueRef.current = value;
  }, [value]);

  const handleSliderChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const newVal = parseInt(e.target.value, 10);
    onChange(newVal);
  };

  const tick = () => {
    const next = valueRef.current + step;
    if (next > max) {
      pause();
      return;
    }
    onChange(next);
  };

  const playForecast = () => {
    if (value >= max) {
      onChange(0);
    }

    if (!intervalRef.current) {
      intervalRef.current = setInterval(tick, 350);
      setIsPlaying(true);
    }
  };

  const pause = () => {
    if (intervalRef.current) {
      clearInterval(intervalRef.current);
      intervalRef.current = null;
    }
    setIsPlaying(false);
  };

  return (
    <div className="custom-range-slider-container">
      <input
        type="range"
        min={0}
        max={max}
        step={step}
        value={value}
        onChange={handleSliderChange}
        className="custom-range-slider-input"
      />
      <div className="custom-range-slider-bottom">
        <span className="custom-range-slider-label">
          {moment(dateFrom).utc().add(value, "hour").format("DD.MM.YY HH:mm")}
        </span>
        {isPlaying ? (
          <i
            className="fas fa-pause custom-range-slider-icon-btn mx-1"
            onClick={pause}
          />
        ) : (
          <i
            className="fas fa-play custom-range-slider-icon-btn mx-1"
            onClick={playForecast}
          />
        )}
      </div>
    </div>
  );
};

export default RangeSlider;
