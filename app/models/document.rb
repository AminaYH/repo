# == Schema Information
#
# Table name: documents
#
#  id              :integer          not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  organisation_id :bigint           not null
#  placemark_id    :bigint
#
# Indexes
#
#  index_documents_on_organisation_id  (organisation_id)
#  index_documents_on_placemark_id     (placemark_id)
#
# Foreign Keys
#
#  fk_rails_...  (organisation_id => organisations.id)
#  fk_rails_...  (placemark_id => placemarks.id)
#
class Document < ApplicationRecord
  include Rails.application.routes.url_helpers
  include ResourceSharable

  has_one_attached :file
  has_one_attached :preview_image
  belongs_to :organisation
  belongs_to :placemark, optional: true
  after_destroy :purge_attached_file

  def preview_url
    preview_image.attached? ? rails_storage_proxy_url(preview_image, disposition: "inline") : nil
  end

  def store_path_in_metadata
    folder_path = self.folder_path || "/"
    if file.attached?
      metadata = file.metadata || {}
      metadata[:path] = "#{folder_path}/#{file.filename}"
      file.attachment.update! metadata: metadata
    end
    file.save
  end

  def attach blob, metadata = nil
    metadata ||= file.metadata if blob.respond_to? :metadata
    file.attach(
      io: blob,
      filename: blob.respond_to?(:original_filename) ? blob.original_filename : blob.filename.to_s,
      content_type: blob.content_type,
      metadata: metadata
    )
    save!

    return unless file.attached?

    store_path_in_metadata
    generate_and_store_preview
  end

  def purge_attached_file
    file.purge_later if file.attached?
  end

  def generate_and_store_preview
    return unless file.attached?

    if file.content_type == "application/pdf"
      generate_pdf_preview
    elsif file.content_type.start_with?("image/") && file.content_type != "image/svg+xml"
      generate_image_preview
    end
  end

  def generate_pdf_preview
    file.open tmpdir: Rails.root.join("tmp") do |uploaded_file|
      tmp_pdf_path = Rails.root.join "tmp", "preview_#{id}_#{file.filename}"
      FileUtils.cp uploaded_file.path, tmp_pdf_path
      begin
        source = "#{tmp_pdf_path}[0]"

        pipeline = ImageProcessing::MiniMagick
                   .source(source)
                   .loader(density: 200)
                   .convert("jpg")
                   .custom { |image| image.colorspace("sRGB").alpha("remove") }
                   .resize_to_limit(400, 400)
                   .strip

        result = pipeline.call
        preview_image.attach io: result, filename: "preview_#{id}.jpg", content_type: "image/jpeg"
      rescue StandardError => error
        Rails.logger.error "Error generating PDF preview: #{error.message}"
        raise
      end
    end
  end

  def generate_image_preview
    file.open tmpdir: Rails.root.join("tmp") do |uploaded_file|
      tmp_path = Rails.root.join "tmp", "image_preview_#{id}_#{file.filename}"
      FileUtils.cp uploaded_file.path, tmp_path
      pipeline = ImageProcessing::MiniMagick.source(tmp_path).auto_orient.resize_to_fill(300, 300).convert("jpg").strip
      result = pipeline.call
      preview_image.attach io: result, filename: "image_preview_#{id}.jpg", content_type: "image/jpg"
      preview_image.blob.save
    end
  rescue StandardError => error
    Rails.logger.error "Error generating image preview: #{error.message}"
    raise
  end
end
