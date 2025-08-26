import React from "react";
import { Badge } from "../Badge";
import { Loader } from "../Loader";

const SideFloatingButton = ({
  icon,
  onClick,
  intersectionsCount,
  type,
  side = "left",
  loading,
}: {
  icon: JSX.Element;
  onClick: () => void;
  intersectionsCount?: number;
  type: "threat" | "action-plan" | "legend";
  side?: "left" | "right";
  loading?: boolean;
}) => {
  return (
    <button
      type="button"
      className={`custom-side-floating-button type-${type} ${side}`}
      onClick={onClick}
    >
      <div className="custom-side-floating-button-content">
        {!loading ? (
          icon
        ) : (
          <div className="custom-side-floating-button-loader">
            <Loader />
          </div>
        )}
        {intersectionsCount && intersectionsCount > 0 && (
          <Badge content={intersectionsCount} />
        )}
      </div>
    </button>
  );
};
export default SideFloatingButton;
