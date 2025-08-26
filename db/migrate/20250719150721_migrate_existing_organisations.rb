class MigrateExistingOrganisations < ActiveRecord::Migration[7.2]
  def up
    Organisation.find_each do |organisation|
      next if organisation.nil?
      next if organisation.workspace.downcase == "public"

      svc = RoutingService.new organisation: organisation
      svc.prepare_routing_tables
    rescue StandardError => error
      Rails.logger.warn "FAILED #{organisation}"
      Rails.logger.error error.message
      Rails.logger.error error.backtrace.join("\n")
      return
    end
  end
end
