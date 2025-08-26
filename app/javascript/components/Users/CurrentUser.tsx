import Axios from "axios";
import { useEffect, useState } from "react";

import { User, UserRole } from "../../types";

const useCurrentUser = () => {
  function hasAccessTo(feature: string) {
    return !!currentUser?.authorizedFeatures.includes(feature);
  }
  function hasRole(roleName: string) {
    return !!currentUser?.roles.find((role) => role.name === roleName);
  }
  const [currentUser, setCurrentUser] = useState<User>();
  useEffect(() => {
    Axios.get("/users/me.json").then(({ data }) => {
      setCurrentUser({
        ...data,
        hasAccessTo,
        hasRole,
        isAdmin: !!data.roles.find((role: UserRole) => role.name === "admin"),
      });
    });
  }, []);

  return currentUser;
};

export default useCurrentUser;
