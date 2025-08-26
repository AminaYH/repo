import { useUserStore } from "../store";

const fetchHandler = async (url: string, options?: RequestInit) => {
  // Default method to GET if not specified
  const method = options?.method?.toUpperCase() || "GET";
  const user = useUserStore.getState().user;

  // If it's a GET request,
  if (method === "GET" && user?.isSuperAdmin) {
    const urlObj = new URL(url, window.location.origin);
    const organisationId = localStorage.getItem("currentOrg");
    if (organisationId) {
      urlObj.searchParams.append("oid", organisationId);
      url = urlObj.toString();
    }
  }

  const response = await fetch(url, options);
  if (!response.ok) {
    throw new Error(response.statusText);
  }

  const contentType = response.headers.get("content-type");
  if (response.status === 204 || !contentType?.includes("application/json")) {
    return null;
  }

  return await response.json();
};

export default fetchHandler;
