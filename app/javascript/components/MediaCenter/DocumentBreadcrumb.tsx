// components/DocumentBreadcrumb.tsx
import React from "react";
import { Props } from "../../types/Document";

export const DocumentBreadcrumb: React.FC<Props> = ({
  rootFolder,
  isRootFolder,
  breadcrumbPath,
  handleBreadcrumbClick,
  handleDrop,
  getDragHandlers,
  addHoverClass,
  removeHoverClass,
}) => {
  let className = "";
  if (!isRootFolder) {
    className = "breadcrumb-item overed-item ";
  }

  return (
    <div className="row">
      <div
        className="d-flex align-items-center flex-wrap"
        style={{
          fontSize: "24px",
          fontWeight: "normal",
          color: "#000",
          marginBottom: "16px",
        }}
      >
        {/* Home icon */}
        <div
          className={className}
          onClick={() => handleBreadcrumbClick(0)}
          {...getDragHandlers({
            target: rootFolder,
            isParent: isRootFolder,
            handleDrop,
            addHoverClass,
            removeHoverClass,
          })}
          style={{
            cursor: "pointer",
            marginRight: "8px",
            color: "#000000",
          }}
        >
          <i className="fas fa-home"></i>
        </div>

        {breadcrumbPath.length > 1 && (
          <span style={{ marginRight: "8px", color: "#aaa" }}>{">"}</span>
        )}

        {breadcrumbPath.map((item, index) => {
          const actualIndex = index; // or your calculation
          if (actualIndex === 0) return null;
          const isLast = actualIndex === breadcrumbPath.length - 1;

          return (
            <React.Fragment key={actualIndex}>
              <div
                className="breadcrumb-item overed-item "
                onClick={() => !isLast && handleBreadcrumbClick(actualIndex)}
                {...getDragHandlers({
                  target: item,
                  isParent: false,
                  handleDrop,
                  addHoverClass,
                  removeHoverClass,
                })}
                style={{
                  cursor: isLast ? "default" : "pointer",
                  marginRight: "8px",
                  color: isLast ? "#111" : "#0d6efd",
                }}
              >
                {item.name}
              </div>
              {!isLast && (
                <span style={{ marginRight: "8px", color: "#aaa" }}>{">"}</span>
              )}
            </React.Fragment>
          );
        })}
      </div>
    </div>
  );
};
