import React from "react";

const ScenarioListItem = ({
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
        <i className="menu-icon fas fa-list" />
        {label}
      </a>
    </li>
  );
};

export default ScenarioListItem;
