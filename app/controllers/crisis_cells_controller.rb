# frozen_string_literal: true

class CrisisCellsController < ApplicationController
  before_action :set_crisis_cell, only: %i[show edit update destroy icon]
  before_action :set_local_organisation, only: %i[index new]

  # GET /crisis_cells or /crisis_cells.json
  def index
    @crisis_cells = crisis_cells
    @crisis_cells = @crisis_cells.where(organisation_id: params[:oid]) if params[:oid]

    authorize @crisis_cells
  end

  # GET /crisis_cells/1 or /crisis_cells/1.json
  def show
    authorize @crisis_cell
  end

  # GET /crisis_cells/new
  def new
    @crisis_cell = CrisisCell.new
    @crisis_cell.organisation = safe_organisation @organisation
    authorize CrisisCell
  end

  # GET /crisis_cells/1/edit
  def edit
    authorize @crisis_cell
    @crisis_cell.fa_icon = @crisis_cell.icon&.filename&.to_s&.gsub ".svg", ""
  end

  # POST /crisis_cells or /crisis_cells.json
  def create
    @crisis_cell = CrisisCell.new crisis_cell_params
    @crisis_cell.organisation = safe_organisation @crisis_cell.organisation

    authorize @crisis_cell

    respond_to do |format|
      if @crisis_cell.save
        format.html do
          redirect_to after_edit_redirect_path, turbolinks: false, notice: t("crisis_cell_created_successfuly")
        end
        format.json { render :show, status: :created, location: @crisis_cell }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @crisis_cell.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /crisis_cells/1 or /crisis_cells/1.json
  def update
    authorize @crisis_cell
    @crisis_cell.organisation = safe_organisation @crisis_cell.organisation

    respond_to do |format|
      if @crisis_cell.update crisis_cell_params
        format.html do
          redirect_to after_edit_redirect_path, turbolinks: false, notice: t("crisis_cell_updated_successfuly")
        end
        format.json { render :show, status: :ok, location: @crisis_cell }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @crisis_cell.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /crisis_cells/1 or /crisis_cells/1.json
  def destroy
    authorize @crisis_cell
    @crisis_cell.destroy!

    respond_to do |format|
      format.html do
        redirect_to after_edit_redirect_path, status: :see_other, notice: t("crisis_cell_destroyed_successfuly")
      end
      format.json { head :no_content }
    end
  end

  # DELETE  /crisis_cells/1.svg
  def icon
    authorize @crisis_cell
    respond_to { |format| format.svg { render xml: @crisis_cell.icon.download if @crisis_cell.icon.attached? } }
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_crisis_cell
    @crisis_cell = CrisisCell.find params[:id]
  end

  def set_local_organisation
    @organisation = organisations.find params[:organisation_id] if params[:organisation_id]
  end

  # Only allow a list of trusted parameters through.
  def crisis_cell_params
    params.require(:crisis_cell).permit(:name, :organisation_id, :fa_icon, :color)
  end

  def after_edit_redirect_path
    current_user.organisation == @crisis_cell.organisation ? crisis_cells_organisations_url : crisis_cells_organisation_url(@crisis_cell.organisation)
  end
end
