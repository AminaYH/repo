import React from "react";

type TooltipProps = {
  text: string;
  position?: "top" | "right" | "bottom" | "left";
  children: React.ReactNode;
};

const Tooltip: React.FC<TooltipProps> = ({
  text,
  position = "top",
  children,
}) => {
  return (
    <div className={`custom-tooltip-container ${position}`}>
      {children}
      <div className="custom-tooltip-text">{text}</div>
    </div>
  );
};

export default Tooltip;
