import $ from "jquery";
const applyCustomPagination = () => {
  $(".ag-paging-page-size .ag-label").html("Par page:");
  $(".ag-paging-row-summary-panel").hide();
  $($(".ag-paging-description span")[0]).html("Page");
  $($(".ag-paging-description span")[2]).html("de");
};

export default applyCustomPagination;
