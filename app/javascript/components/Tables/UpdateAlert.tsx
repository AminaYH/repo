import React, { useEffect, useState } from "react";

const UpdateAlert = ({ collection, collectionName, applyFilter }) => {
  const [updateSummary, setUpdateSummary] = useState({
    alerts: [],
    warnings: [],
  });
  const [currentFilter, setCurrentFilter] = useState<string | undefined>(
    undefined
  );
  useEffect(() => {
    const summary = {
      alerts: collection.filter((d) => {
        const daySinceUpdate =
          (new Date().getTime() - new Date(d.updatedAt).getTime()) /
          (1000 * 3600 * 24);
        return daySinceUpdate > 730;
      }),
      warnings: collection.filter((d) => {
        const daySinceUpdate =
          (new Date().getTime() - new Date(d.updatedAt).getTime()) /
          (1000 * 3600 * 24);
        return daySinceUpdate > 365 && daySinceUpdate <= 730;
      }),
    };
    setUpdateSummary(summary);
    if (currentFilter) applyFilter(summary[currentFilter]);
  }, [collection]);

  const filter = (type) => {
    if (currentFilter == type) {
      applyFilter(collection);
      setCurrentFilter(undefined);
    } else {
      applyFilter(updateSummary[type]);
      setCurrentFilter(type);
    }
  };

  return (
    <div className="row">
      {updateSummary.alerts.length > 0 && (
        <div className="col-md" onClick={() => filter("alerts")}>
          <div
            style={{
              cursor: "pointer",
              outline: currentFilter === "alerts" ? "2px solid" : "",
            }}
            className="alert alert-inpage alert-danger"
          >
            <i className="fas fa-exclamation-triangle pe-1"></i>
            {updateSummary.alerts.length} {collectionName} n'ont pas été
            vérifiés depuis 2 ans
          </div>
        </div>
      )}
      {updateSummary.warnings.length > 0 && (
        <div className="col-md" onClick={() => filter("warnings")}>
          <div
            style={{
              cursor: "pointer",
              outline: currentFilter === "warnings" ? "2px solid" : "",
            }}
            className="alert alert-inpage alert-warning"
          >
            <i className="fas fa-clock pe-1"></i>
            {updateSummary.warnings.length} {collectionName} n'ont pas été
            vérifiés depuis 1 an
          </div>
        </div>
      )}
    </div>
  );
};

export default UpdateAlert;
