import React from "react";
import ReactDOM from "react-dom/client";

type Components = Record<string, React.ElementType>;

export default function mount(components: Components): void {
  document.addEventListener("DOMContentLoaded", (e) => {
    alert("DSF");
    console.log("DOMContentLoaded", e);
    const mountPoints = document.querySelectorAll("[data-react-class]");
    mountPoints.forEach((mountPoint) => {
      const { dataset } = mountPoint as HTMLElement;
      const componentName = dataset.reactClass;
      if (componentName) {
        const Component = components[componentName];
        if (Component) {
          const props = JSON.parse(dataset.props as string);
          const root = ReactDOM.createRoot(mountPoint);
          console.log(
            "Mounting",
            componentName,
            "on",
            mountPoint,
            "with",
            props,
          );
          root.render(<Component {...props} />);
        } else {
          console.warn(
            "WARNING: No component found for: ",
            dataset.reactClass,
            components,
          );
        }
      }
    });
  });
}

alert("MOUNT");
