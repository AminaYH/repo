# frozen_string_literal: true

class EventsController < ApplicationController
  before_action :set_breadcrumbs
  before_action :set_event, only: %i[show]
  before_action :set_events, only: %i[index checklist]

  # GET /events or /events.json
  def index
    date_since = params[:since]
    date_until = params[:until]
    event_types = params[:event_types]
    @q = @events

    @q = @q.where(organisation: current_user.organisation) unless current_user.superadmin?
    @q = @q.ransack params[:q]
    @q.sorts = "id DESC" if @q.sorts.empty?

    @events = @q.result
    if date_since && date_until
      @events = @events.between(Date.parse(date_since).beginning_of_day, Date.parse(date_until).end_of_day)
    end
    @events = @events.of_types(event_types) if event_types
    @events = @events.where(forecast_bulletin_id: params[:forecast_bulletin_id]) if params[:forecast_bulletin_id]
    @events = @events.page params[:page]
    authorize @events
  end

  def checklist
    @events = @events.where type: "Event::Checklist"
    @events = @events.order "id DESC"
    @events = @events.page params[:page]
    authorize @events
  end

  # GET /events/1 or /events/1.json
  def show
  end

  def types
    authorize Event
  end

  private

  def set_breadcrumbs
    add_breadcrumb t("event").pluralize, events_path
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_event
    @event = Event.find params[:id]
    authorize @event.becomes(Event)
  end

  def set_events
    @events = @organisation.events

    @events = Event.all if current_user.superadmin? && !params[:oid]
  end

  # Only allow a list of trusted parameters through.
  def event_params
    params.require(:event).permit(:title, :occured_at, :type, :details, :created_by_id)
  end
end
