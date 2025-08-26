import React from "react";

const ForecastBulletinListItem = ({
  isSelected,
  onClick,
  label,
}: {
  isSelected: boolean;
  onClick: () => void;
  label: string;
}) => {
  return (
    <li className={isSelected ? "selected" : ""} onClick={onClick}>
      <a role="button">
        <i className="menu-icon fas fa-chart-line" />
        {label}
      </a>
    </li>
  );
};

export default ForecastBulletinListItem;
