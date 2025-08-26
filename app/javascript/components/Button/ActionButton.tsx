import React from "react";

const ActionButton = ({
  text,
  icon,
  onClick,
}: {
  text: string;
  icon: React.ReactNode;
  onClick: () => void;
}) => {
  return (
    <button className="action-button" onClick={onClick}>
      <span>
        {icon}
        {text}
      </span>
    </button>
  );
};

export default ActionButton;
