# frozen_string_literal: true

class ContactsController < ApplicationController
  include ProtectedFieldHelper

  before_action :set_contact, only: %i[show touch update destroy]
  before_action :set_contacts, only: %i[index search]
  before_action :underscore_params!

  # GET /contacts.json
  def index
    authorize @contacts
  end

  # GET /contacts/1.json
  def show
    authorize @contact
  end

  # POST /contacts.json
  def create
    @contact = Contact.new contact_params
    @contact.organisation = safe_organisation @contact.organisation

    authorize @contact

    if @contact.save
      render :show, status: :created, location: @contact
    else
      render json: @contact.errors, status: :unprocessable_entity
    end
  end

  # POST /contacts/batch.json
  def batch
    authorize Contact
    organisation = current_user.organisation
    n_up = 0
    n_create = 0
    batch_params[:data].each do |d|
      existing = organisation.authorized_contacts.find_by first_name: d[:first_name], last_name: d[:last_name]
      if existing
        existing.update d.except(:stake)
        n_up += 1
      else
        Contact.create!(d.except(:stake).deep_merge({organisation:}))
        n_create += 1
      end
    end
    respond_to { |format| format.json { render json: {created: n_create, updated: n_up}, status: :ok } }
  end

  # PATCH/PUT /contacts/1.json
  def update
    authorize @contact
    @contact.organisation = safe_organisation @contact.organisation

    if @contact.update contact_params
      render :show, status: :ok, location: @contact
    else
      render json: @contact.errors, status: :unprocessable_entity
    end
  end

  def touch
    authorize @contact

    if @contact.touch # rubocop:disable Rails/SkipsModelValidations
      render :show, status: :ok, location: @contact
    else
      render json: @contact.errors, status: :unprocessable_entity
    end
  end

  # DELETE /contacts/1.json
  def destroy
    authorize @contact
    @contact.destroy!
  end

  def search
    authorize Contact
    q = params[:q].gsub "'", "''"
    @contacts = @contacts.where(organisation_id: params[:oid]) if current_user.superadmin? && params[:oid]
    results = @contacts.where("first_name ILIKE '%#{q}%' OR last_name ILIKE '%#{q}%' OR title ILIKE '%#{q}%' ")
                       .order(Arel.sql("levenshtein(concat(first_name,' ',last_name,' ',title), '#{q}')")).limit(10)
    respond_to { |format| format.json { render json: results } }
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_contact
    @contact = Contact.find params[:id]
  end

  def set_contacts
    @contacts = @organisation.contacts
  end

  # Only allow a list of trusted parameters through.
  def contact_params
    params.permit(
      :oid,
      :contact,
      :title,
      :first_name,
      :last_name,
      :phone,
      :alt_phone,
      :email,
      :organisation_id,
      :q,
      tags: []
    )
  end

  def batch_params
    params.permit :format, data: %i[title first_name last_name phone alt_phone email stake tags]
  end
end
