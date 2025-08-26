import React, { useState } from "react";
import { createPortal } from "react-dom";
import KeyrosModal from "../Modal";
import { Button } from "react-bootstrap";
import axios from "axios";

const UserHeader = () => {
  const [isLogoutModalOpen, setLogoutModalOpen] = useState(false);
  const csrfToken = document.querySelector("[name=csrf-token]").content;
  axios.defaults.headers.common["X-CSRF-TOKEN"] = csrfToken;

  const closeSession = () => {
    axios
      .delete("/users/sign_out")
      .catch(({ response }) => {
        console.error(response);
      })
      .finally(() => {
        window.location.href = "/users/sign_in";
      });
  };

  const container = document.getElementById("user-logout");
  if (container)
    return createPortal(
      <>
        <a
          className={`nav-link user-logout`}
          href="#"
          onClick={() => setLogoutModalOpen(true)}
        >
          Se déconnecter
        </a>
        <KeyrosModal
          title="Déconnexion"
          show={isLogoutModalOpen}
          
          onHide={() => setLogoutModalOpen(false)}
          children={<p> Êtes vous sur de vouloir vous déconnecter ?</p>}
          footer={
            <>
              <Button onClick={() => closeSession()}> Oui </Button>
              <Button onClick={() => setLogoutModalOpen(false)}>Annuler</Button>
            </>
          }
        />
      </>,
      container,
    );
};
export default UserHeader;
