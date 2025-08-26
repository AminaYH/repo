module ImageUploadHelper
  def image_upload_field form,
                         attribute: :image,
                         preview_id: nil,
                         allowed_types: ["image/jpeg", "image/png", "image/svg+xml"]
    preview_id ||= "#{form.object_name}_#{attribute}_preview"
    current_image = form.object.__send__ attribute

    Rails.logger.warn current_image
    # Generate the preview HTML
    preview_html = content_tag :div, id: preview_id, class: "img-preview-placeholder" do
      if current_image.attached?
        begin
          image_tag current_image, class: "img-preview"
        rescue StandardError
          content_tag :span, "Pas encore de logo. Cliquez pour en ajouter un...."
        end
      else
        content_tag :span, "Pas encore de logo. Cliquez pour en ajouter un...."
      end
    end
    # Combine all elements
    <<~HTML.html_safe
          <div class="image-upload-field">
              <label class="preview-container text-center">
                #{preview_html}
                <label>Cliquez pour charger un nouveau ficher...</label>
                <input type="file" class="d-none form-control form-control-sm form-control-file gutter-4" name="#{form.object_name}[#{attribute}]" id="#{form.object_name}_#{attribute}" accept="#{allowed_types.join ","}" data-target="##{preview_id}"/>
                <small class="form-text text-muted">
                  Formats authorisés: #{allowed_types.map { |t| t.split("/").last.upcase }
      .join(", ")}
                </small>
              </label>
          </div>

          <script>
          function initImageUpload() {
              const fileInput = document.getElementById('#{form.object_name}_#{attribute}');
              const preview = document.getElementById('#{preview_id}');

              if (fileInput) {
                fileInput.addEventListener('change', function(e) {
                  const file = e.target.files[0];
                  if (file) {
                    const reader = new FileReader();

                    reader.onload = function(event) {
                      if (file.type === 'image/svg+xml') {
                        preview.innerHTML = `<embed src="${event.target.result}" type="image/svg+xml" class="img-preview">`;
                      } else {
                        preview.innerHTML = `<img src="${event.target.result}" class="img-preview">`;
                      }
                    }

                    reader.readAsDataURL(file);
                  }
                });
              }
            }
            document.addEventListener('turbo:load', initImageUpload);
            document.addEventListener('DOMContentLoaded', initImageUpload);
          </script>

          <style>
            .img-preview {
              max-width: 100%;
              max-height: 200px;
              display: block;
              margin: 10px auto;
            }
            .img-preview-placeholder {
              width: 100%;
              min-height: 220px;
              display: flex;
              align-items: center;
              justify-content: center;
              background-color: #f8f9fa;
              border: 1px dashed #dee2e6;
              border-radius: 4px;
              color: #6c757d;
            }
            .preview-container {
              min-height: 220px;
              width: 100%;
              cursor: pointer;
              position: relative;
            }
            .preview-container:hover img {
              box-shadow: 0 0 10px lightgrey;
              opacity: 0.5;
            }
            .preview-container label {
              display: none;
              position: absolute;
              top: 50%;
              left: 50%;
              transform: translate(-50%, -50%);
              padding: 6px;
              border: 1px solid black;
              background-color: grey;
              color: white;
              font-weight: bold;
              pointer-events:none;
            }
            .preview-container:hover label {
              display:block;
            }
          </style>
    HTML
  end
end
