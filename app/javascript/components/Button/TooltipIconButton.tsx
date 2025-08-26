import React from "react";

import { Tooltip } from "../Tooltip";

const TooltipIconButton = ({
  tooltipText,
  tooltipPosition = "top",
  icon,
  onClick,
  disabled = false,
  className = "",
}: {
  tooltipText: string;
  tooltipPosition?: "top" | "bottom" | "left" | "right";
  icon: React.ReactNode;
  onClick: () => void;
  disabled?: boolean;
  className?: string;
}) => {
  return (
    <Tooltip text={tooltipText} position={tooltipPosition}>
      <button
        type="button"
        className={`custom-tooltip-icon-button ${className ? className : ""}`}
        onClick={onClick}
        disabled={disabled}
      >
        {icon}
      </button>
    </Tooltip>
  );
};

export default TooltipIconButton;
