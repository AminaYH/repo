export const organisationAugmentedUrl = (url: string) => {
  const queryParams = new URLSearchParams(location.search);
  if (!url.indexOf("?")) url += "?";
  if (queryParams.get("oid")) return url + "&oid=" + queryParams.get("oid");
  if (localStorage.getItem("currentOrg"))
    return url + "&oid=" + localStorage.getItem("currentOrg");
  return url;
};
