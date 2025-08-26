# frozen_string_literal: true

class SubMapBuilder < ApplicationJob
  queue_as :default

  def perform params
    # begin
    organisation = Organisation.find params[:child_organisation_id]
    organisation.parent.maps.first.make_sub_map name: organisation.name, organisation: organisation
    # rescue StandardError
    # end
  end
end
