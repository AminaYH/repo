class MediaCenterController < ApplicationController
  before_action :set_document, only: %i[show update_path destroy]
  before_action :set_documents, only: %i[index search]

  def index
    authorize Document
    tree = build_directory_tree @documents
    respond_to do |format|
      format.json { render json: tree }
      format.html { render :index }
    end
  end

  def show
    authorize @document
    respond_to do |format|
      format.json do
        render json: {
          id: @document.id,
          name: @document.file.filename.to_s,
          metadata: @document.file.blob.metadata,
          previewUrl: @document.preview_url,
          url: rails_blob_url(@document.file, disposition: "inline", only_path: false)
        }
      end
      format.html
    end
  end

  def folder_contents
    path = params[:path] || "/"
    path = "/" if path.blank? || path == "."
    tree = build_directory_tree Document.all
    virtual_folder = find_virtual_folder tree, path
    if virtual_folder
      render json: {
        path: path,
        folders: virtual_folder[:children].filter { |c| c[:type] == "folder" },
        files: virtual_folder[:children].filter { |c| c[:type] == "file" }
      }
    else
      render json: {error: "Folder not found"}, status: :not_found
    end
  end

  def create
    uploaded_file = params[:file]
    folder_path = params[:folder_path] || "/"
    organisationid = params[:oid]
    folder_path = folder_path.strip
    folder_path = "/" if folder_path.blank? || folder_path == "."
    if uploaded_file.nil?
      render json: {error: "No file uploaded"}, status: :unprocessable_entity
      return
    end
    authorize @document
    @document = Document.new title: uploaded_file.original_filename,
                             folder_path: folder_path,
                             organisation_id: organisationid
    @document.organisation = safe_organisation @document.organisation
    @document.attach uploaded_file
    if @document.save
      render json: {
        message: "Document uploaded successfully",
        id: @document.id,
        folder_path: @document.folder_path,
        url: if @document.file.present?
               rails_blob_url @document.file, disposition: "attachment", only_path: false
             else
               nil
             end
      }
    else
      render json: {error: @document.errors.full_messages}, status: :unprocessable_entity
    end
  rescue StandardError => error
    Rails.logger.error "File upload failed: #{error.message}"
    render json: {error: "Internal Server Error", details: error.message}, status: :internal_server_error
  end

  def destroy
    authorize @document
    @document.destroy!
    render json: {message: "Document deleted successfully"}, status: :ok
  rescue ActiveRecord::RecordNotFound
    render json: {error: "Document not found"}, status: :not_found
  rescue StandardError => error
    Rails.logger.error "Failed to delete document: #{error.message}"
    render json: {error: "Internal Server Error", details: error.message}, status: :internal_server_error
  end

  def update_path
    authorize @document
    @document.folder_path = params[:new_path]
    metadata = @document.file.metadata
    metadata[:path] = params[:new_path]
    @document.file.blob.update! metadata: metadata
    @document.save!
    render json: {message: "Document path updated successfully", new_path: params[:new_path]}
  end

  def search
    authorize Document
    query = params[:q].to_s.strip.downcase
    return render json: [] if query.blank?

    results = @documents.joins(:file_attachment, :file_blob)
                        .where("LOWER(active_storage_blobs.filename) LIKE ?", "%#{query}%")
                        .order(updated_at: :desc)
    render json: results.map { |doc| format_document(doc) }
  end

  private

  def build_directory_tree documents
    root = {name: "Root", type: "folder", children: [], path: "/"}

    documents.order(updated_at: :desc).each do |doc|
      metadata = begin
                   doc.file.blob.metadata
                 rescue StandardError
                   {}
                 end
      folder_path = doc.folder_path.to_s.strip
      folder_path = "/" if folder_path.blank? || folder_path == "."

      parts = folder_path.split("/").reject(&:blank?)

      current_node = root

      parts.each do |part|
        found = current_node[:children].find { |n| n[:name] == part && n[:type] == "folder" }
        unless found
          found = {
            name: part,
            type: "folder",
            children: [],
            path: File.join(current_node[:path], part),
            metadata: {}
          }
          current_node[:children] << found
        end
        current_node = found
      end

      current_node[:children] << {
        id: doc.id,
        name: doc.file.filename.to_s,
        type: "file",
        url: doc.file.present? ? url_for(doc.file) : nil,
        metadata: metadata,
        previewUrl: doc.preview_url,
        folderPath: folder_path
      }
    end

    root
  end

  def find_virtual_folder node, target_path
    return node if node[:path] == target_path

    node[:children].each do |child|
      next unless child[:type] == "folder"

      found = find_virtual_folder child, target_path
      return found if found
    end
    nil
  end

  def format_document doc
    {
      id: doc.id,
      name: doc.file.filename.to_s,
      metadata: doc.file.blob.metadata,
      previewUrl: doc.preview_url,
      url: url_for(doc.file)
    }
  end

  def set_document
    @document = Document.find params[:id]
  end

  def set_documents
    @documents = @organisation.documents
  end
end
