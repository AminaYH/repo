# frozen_string_literal: true

class DocumentationPagesController < ApplicationController
  before_action :set_documentation_page, only: %i[show edit update destroy]

  # GET /documentation_pages or /documentation_pages.json
  def index
    @documentation_pages = DocumentationPage.all
    authorize @documentation_pages
  end

  # GET /documentation_pages/1 or /documentation_pages/1.json
  def show
  end

  # GET /documentation_pages/new
  def new
    @documentation_page = DocumentationPage.new
    authorize @documentation_page
  end

  # GET /documentation_pages/1/edit
  def edit
  end

  # POST /documentation_pages or /documentation_pages.json
  def create
    @documentation_page = DocumentationPage.new documentation_page_params
    authorize @documentation_page

    respond_to do |format|
      if @documentation_page.save
        format.html do
          redirect_to documentation_page_url(@documentation_page),
                      notice: "Documentation page was successfully created."
        end
        format.json { render :show, status: :created, location: @documentation_page }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @documentation_page.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /documentation_pages/1 or /documentation_pages/1.json
  def update
    respond_to do |format|
      if @documentation_page.update documentation_page_params
        format.html do
          redirect_to documentation_page_url(@documentation_page),
                      notice: "Documentation page was successfully updated."
        end
        format.json { render :show, status: :ok, location: @documentation_page }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @documentation_page.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /documentation_pages/1 or /documentation_pages/1.json
  def destroy
    @documentation_page.destroy

    respond_to do |format|
      format.html { redirect_to documentation_pages_url, notice: "Documentation page was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_documentation_page
    @documentation_page = DocumentationPage.find params[:id]
    authorize @documentation_page
  end

  # Only allow a list of trusted parameters through.
  def documentation_page_params
    params.require(:documentation_page).permit(:title, :position, :parent_page_id, :view_path, roles: [])
  end
end
