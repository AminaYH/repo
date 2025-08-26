import React from "react";

const CustomIcon = ({ className }: { className?: string }) => (
  <svg
    className={className}
    xmlns="http://www.w3.org/2000/svg"
    viewBox="0 0 462.78 210.34"
    width="1em"
    height="1em"
  >
    <path
      d="M231.44,94.34c-43.4,0-71.1,16.1-89,26.2-54.5,30.3-63.4,70.2-112.5,85.3h402.9c-49.1-15.1-58-55-112.4-85.4-17.9-10-45.7-26.1-89-26.1Z"
      fill="currentColor"
      stroke="black"
      strokeWidth={9}
      strokeMiterlimit={10}
    />
    <path
      d="M277.11,49.1L231.44,4h-.11l-45.67,45.1h29.78v111.45h32V49.1h29.67Z"
      fill="currentColor"
      stroke="black"
      strokeWidth={8}
      strokeMiterlimit={10}
    />
  </svg>
);

export default CustomIcon;
