import React from "react";

const Badge = ({
  content,
}: {
  content: string | number;
  visible?: boolean;
}) => {
  return <span className="custom-badge">{content}</span>;
};

export default Badge;
