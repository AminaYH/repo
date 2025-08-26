import React, { useEffect, useState } from "react";
import { useUserStore } from "../store";

import type { User } from "../types";

interface WithCurrentUserProps {
  user: User;
  organisationId: number;
}

export default function withInitDataStored<P extends WithCurrentUserProps>(
  WrappedComponent: React.ComponentType<P>
) {
  return function WrapperComponent(
    props: P & WithCurrentUserProps
  ): JSX.Element {
    const setUser = useUserStore((state) => state.setUser);
    const [isDataLoaded, setIsDataLoaded] = useState<boolean>(false);

    useEffect(() => {
      setUser(props.user);
      localStorage.setItem("currentOrg", props.organisationId.toString());
      setIsDataLoaded(true);
    }, [props.user, props.organisationId, setUser]);

    return isDataLoaded ? (
      <WrappedComponent {...props} />
    ) : (
      <div>Loading...</div>
    );
  };
}
