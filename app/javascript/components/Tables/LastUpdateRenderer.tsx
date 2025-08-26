import { CustomCellRendererProps } from "ag-grid-react";
import moment from "moment";
import React, { useState } from "react";
import KeyrosModal from "../Modal";
import { Button } from "react-bootstrap";
import axios from "axios";
import { Toast } from "../Toast";

const LastUpdateRenderer = (urlRoot, onTouch) => {
  return (props: CustomCellRendererProps) => {
    const [confirming, setConfirming] = useState(false);
    const touchRow = () => {
      let touchedRow = props.node.data;
      axios
        .patch(`${urlRoot}/${touchedRow["id"]}/touch.json`)
        .then((data) => onTouch(data))
        .catch((res) => {
          const errors = res.response.data;
          Toast.error({
            title: res.response.statusText,
            html: Object.keys(errors)
              .map((k) => `<li><b>${k}</b> : ${errors[k][0]}</li>`)
              .join(""),
          });
        });
    };

    const daySinceUpdate =
      (new Date().getTime() - new Date(props.value).getTime()) /
      (1000 * 3600 * 24);
    const updateClass =
      daySinceUpdate > 730
        ? "alert"
        : daySinceUpdate > 365
        ? "warning"
        : "none";
    return (
      <>
        <span
          className={`badge bg-${
            updateClass === "alert"
              ? "danger"
              : updateClass === "warning"
              ? "warning text-dark"
              : "light text-dark"
          }`}
          style={{ cursor: updateClass !== "none" ? "pointer" : "default" }}
          title={
            updateClass !== "none"
              ? "Confirmer que ces données sont à jour"
              : ""
          }
          onClick={() => {
            if (updateClass !== "none") setConfirming(true);
          }}
        >
          {moment(props.value).format("DD/MM/YYYY")}
        </span>
        <KeyrosModal
          title={"Mettre à jour"}
          show={confirming}
          children={
            <p>Voulez vous confirmer que ces informations sont à jour ?</p>
          }
          footer={
            <>
              <Button onClick={touchRow}> Oui </Button>
              <Button onClick={() => setConfirming(false)}>Annuler</Button>
            </>
          }
        />
      </>
    );
  };
};
export default LastUpdateRenderer;
