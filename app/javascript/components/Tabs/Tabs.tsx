import React, { useState, ReactNode } from "react";

type Tab = {
  label: string;
  content: ReactNode;
};

const Tabs = ({
  tabs,
  selectedIndex,
  onTabChange,
}: {
  tabs: Tab[];
  selectedIndex?: number;
  onTabChange?: (index: number) => void;
}) => {
  const [internalIndex, setInternalIndex] = useState(0);

  const handleTabClick = (index: number) => {
    if (onTabChange) {
      onTabChange(index);
    } else {
      setInternalIndex(index);
    }
  };

  const activeIndex = selectedIndex ?? internalIndex;

  return (
    <div className="custom-tabs">
      <div className="custom-tab-list">
        {tabs.map((tab, index) => (
          <button
            key={index}
            className={`custom-tab-button ${
              index === activeIndex ? "active" : ""
            }`}
            onClick={(e) => {
              e.stopPropagation();
              handleTabClick(index);
            }}
          >
            {tab.label}
          </button>
        ))}
      </div>
      <div className="custom-tab-content">{tabs[activeIndex]?.content}</div>
    </div>
  );
};

export default Tabs;
