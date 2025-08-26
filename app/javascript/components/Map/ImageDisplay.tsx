import React, { useState } from "react";
import ReactDOM from "react-dom";

type Image = { url: string; createdAt: string };

type Props = {
  images: Image[];
  onImageClick?: () => void;
};

const ImageDisplay = ({ images, onImageClick }: Props) => {
  const [openImages, setOpenImages] = useState(false);
  const [selectedIndex, setSelectedIndex] = useState(0);

  if (!images.length) return null;
  const stretchMode = images.length <= 2;

  const handlePrev = (e: React.MouseEvent) => {
    e.stopPropagation();
    setSelectedIndex((prev) => (prev > 0 ? prev - 1 : prev));
  };

  const handleNext = (e: React.MouseEvent) => {
    e.stopPropagation();
    setSelectedIndex((prev) => (prev < images.length - 1 ? prev + 1 : prev));
  };

  return (
    <div className="image-display">
      <div className={`hide-container ${stretchMode ? "stretch" : "scroll"}`}>
        {images.map(({ url, createdAt }, i) => (
          <div
            key={i}
            className={`image-box ${stretchMode ? "stretch" : "scroll"}`}
            onClick={() => {
              setSelectedIndex(i);
              setOpenImages(true);
              onImageClick?.();
            }}
          >
            <img src={url} alt={`thumb-${i}`} className="image-thumb" />
            <div className="date-label">
              {new Date(createdAt).toLocaleDateString()}
            </div>
          </div>
        ))}
      </div>

      {openImages &&
        ReactDOM.createPortal(
          <div
            className="modal-image-display"
            onClick={() => setOpenImages(false)}
          >
            <div
              className="nav-button left"
              onClick={handlePrev}
              style={{
                visibility: selectedIndex === 0 ? "hidden" : "visible",
              }}
            >
              &#8249;
            </div>
            <div className="modal-gallery" onClick={(e) => e.stopPropagation()}>
              <img
                src={images[selectedIndex].url}
                alt="selected"
                className="modal-image"
              />
            </div>
            <div
              className="nav-button right"
              onClick={handleNext}
              style={{
                visibility:
                  selectedIndex === images.length - 1 ? "hidden" : "visible",
              }}
            >
              &#8250;
            </div>
            <div
              className="close-button-modal"
              onClick={(e) => {
                e.stopPropagation();
                setOpenImages(false);
              }}
            >
              &times;
            </div>
          </div>,
          document.body
        )}
    </div>
  );
};

export default ImageDisplay;
