import React, { useMemo, useEffect, useState } from "react";
import { useMapStore, useSelectionStore, useUserStore } from "../../store";

import CheckListForm from "../FeatureInfo/CheckListForm";
import ActionPlansCompare from "../ActionPlan/ActionPlansCompare";
import StakeInfo from "./StakeInfo";

import { ActionButton } from "../Button";
import { SidePanel } from "../Panel";
import { Title } from "../Text";

import type { MapLayerAbstraction, StakeProperties } from "../../types";
import { Conversations } from "../Conversation";
import { Tabs } from "../Tabs";

const StakePanel = ({ layers }: { layers: MapLayerAbstraction[] }) => {
  // Store
  const currentUser = useUserStore((state) => state.user);
  const selectedStakes = useSelectionStore((state) => state.selectedStakes);
  const setSelectedStakes = useSelectionStore(
    (state) => state.setSelectedStakes
  );

  const setEditingStakes = useSelectionStore((state) => state.setEditingStakes);
  const setUpdatedStake = useSelectionStore((state) => state.setUpdatedStake);
  const setEditingStakeGeometry = useSelectionStore(
    (state) => state.setEditingStakeGeometry
  );
  const mapMode = useMapStore((state) => state.mapMode);
  const setMapMode = useMapStore((state) => state.setMapMode);

  // States
  const [stake, setStake] = useState<StakeProperties>();
  const [showCheckList, setShowCheckList] = useState(false);
  const [showActionPlans, setShowActionPlans] = useState(false);
  const [weather, setWeather] = useState({});

  // UseEffects
  useEffect(() => {
    if (
      selectedStakes.length === 1 &&
      selectedStakes[0]._info !== "none" &&
      selectedStakes[0].layerId !== "routeLine"
    ) {
      setStake(selectedStakes[0]);
    } else {
      setStake(undefined);
    }
  }, [selectedStakes]);

  // Handlers
  const handleUpdateStake = (stake) => {
    setUpdatedStake(stake);
  };

  const handleEditStake = (stake) => {
    setEditingStakes([[stake.layerId, stake.id]]);
  };

  const handleEditStakeGeometry = (stake) => {
    setMapMode("edit");
    setEditingStakeGeometry({
      layerId: stake.layerId,
      id: stake.id,
    });
  };

  const handleClose = () => {
    setSelectedStakes([]);
    setShowActionPlans(false);
  };

  const handleSeedCompany = () => {
    if (!stake) return;
    location.href = `/organisations/new?epci=${stake.id}`;
  };

  // Memoized values
  const layer = useMemo(() => {
    if (!stake) return undefined;
    return layers.find((l) => l.id === stake.layerId);
  }, [stake, layers]);

  const isShowActionButtons = useMemo(() => {
    return (
      layer?.layerType === "stake" &&
      !["Zones de baignade", "EPCI", "Départment"].includes(layer?.name) &&
      !layer?.id?.includes("-imp-")
    );
  }, [layer]);

  const isEditable = useMemo(() => {
    if (!stake && !!currentUser) return false;
    return mapMode !== "selection" && currentUser?.isAdmin;
  }, [stake, currentUser, mapMode]);

  const isStakeConfigurable = useMemo(() => {
    if (!stake) return false;
    return stake._configurable;
  }, [stake]);

  const isStakeGeometryEditable = useMemo(() => {
    if (!stake) return false;
    return stake._isGeometryEditable;
  }, [stake]);

  return (
    <>
      {isStakeConfigurable && (
        <ActionPlansCompare
          feature={stake}
          show={showActionPlans}
          onClose={() => setShowActionPlans(false)}
          impactHour={(stake as StakeProperties)["dys_in"]}
        ></ActionPlansCompare>
      )}

      <SidePanel open={!!stake} onClose={handleClose}>
        <Title text={stake?.label || ""} />
        <Tabs
          tabs={[
            {
              label: "Infos",
              content: (
                <div
                  style={{
                    display: "flex",
                    flexDirection: "column",
                    justifyContent: "space-between",
                    flex: 1,
                    overflow: "hidden",
                  }}
                >
                  <>
                    <div id="stake-info">
                      {stake && (
                        <StakeInfo
                          stake={stake as StakeProperties}
                          names={layer?.publicNames}
                          currentUser={currentUser}
                          onFunctionalChanged={handleUpdateStake}
                          onSetWeather={(data) =>
                            setWeather(Object.values(data))
                          }
                        />
                      )}

                      {layer?.name == "Zones de baignade" && (
                        <div style={{ marginLeft: 70 }}>
                          <ActionButton
                            text="Check-list"
                            icon={<i className="fas fa-clipboard-check"></i>}
                            onClick={() => setShowCheckList(true)}
                          />
                        </div>
                      )}
                    </div>

                    {showCheckList && (
                      <CheckListForm
                        onClose={(ft) => {
                          handleUpdateStake(ft);
                          setShowCheckList(false);
                        }}
                        opening={[
                          stake?.["d0"],
                          stake?.["d05"],
                          stake?.["d1"],
                          stake?.["d2"],
                        ]}
                        weather={weather}
                        feature={stake}
                      />
                    )}
                  </>
                  {isShowActionButtons && (
                    <div>
                      <ActionButton
                        text="Visualiser les plans d'actions"
                        icon={<i className="fas fa-eye"></i>}
                        onClick={() => setShowActionPlans(true)}
                      />
                      {isEditable && (
                        <>
                          {isStakeConfigurable && (
                            <ActionButton
                              text="Configurer l'infrastructure"
                              icon={<i className="fas fa-edit"></i>}
                              onClick={() => handleEditStake(stake)}
                            />
                          )}
                          {isStakeGeometryEditable && (
                            <ActionButton
                              text="Modifier la géométrie"
                              icon={<i className="fas fa-draw-polygon"></i>}
                              onClick={() => handleEditStakeGeometry(stake)}
                            />
                          )}
                        </>
                      )}
                    </div>
                  )}
                  {layer?.name === "EPCI" && (
                    <ActionButton
                      text="Créer une organisation"
                      icon={<i className="fas fa-seedling"></i>}
                      onClick={handleSeedCompany}
                    />
                  )}
                </div>
              ),
            },
            {
              label: "Conversations",
              content: (
                <>
                  {layer && stake && (
                    <Conversations
                      baseUrl={`/layers/${layer.id}/features/${stake.id}`}
                    />
                  )}
                </>
              ),
            },
          ]}
        />
      </SidePanel>
    </>
  );
};

export default StakePanel;
