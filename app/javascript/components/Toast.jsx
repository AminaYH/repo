import React from "react";
import Swal from "sweetalert2";
import withReactContent from "sweetalert2-react-content";

const MySwal = withReactContent(Swal);

const Toast = {
  toast: (props) =>
    MySwal.fire({
      title: <p>Alerte</p>,
      timer: 5000,
      toast: true,
      showConfirmButton: false,
      position: "top-end",
      ...props,
    }),
  success: (props) => Toast.toast({ icon: "success", ...props }),
  error: (props) => {
    props.html ||= Object.keys(props.errors || {})
      .map((k) => `<li><b>${k}</b> : ${props.errors[k][0]}</li>`)
      .join("");
    Toast.toast({ icon: "error", ...props });
  },
  info: (props) => Toast.toast({ icon: "info", ...props }),
};

export { Toast };
