import MouseWheelZoom from "ol/interaction/MouseWheelZoom.js";

class CustomWheelZoom extends MouseWheelZoom {
  constructor(options) {
    options = options ? options : {};

    super(options);
    this.deltaPerZoom_ = options.deltaPerZoom || 200;

    function detectTrackPad(e) {
      let isTrackpad = false;
      if (e.wheelDeltaY) {
        if (Math.abs(e.deltaY) % 120 !== 0) {
          isTrackpad = true;
        }
      } else if (e.deltaMode === 0) {
        isTrackpad = true;
      }
      this.deltaPerZoom_ = isTrackpad ? 200 : 5;
      console.log(
        e.wheelDeltaY,
        e.deltaY,
        isTrackpad,
        isTrackpad ? "Trackpad detected" : "Mousewheel detected",
        this.deltaPerZoom_,
      );
    }

    document.addEventListener("mousewheel", detectTrackPad, false);
    document.addEventListener("DOMMouseScroll", detectTrackPad, false);
  }
}

export default CustomWheelZoom;
