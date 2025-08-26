# frozen_string_literal: true

module VigicruesService
  module_function

  OBS_URL = "https://www.vigicrues.gouv.fr/services/observations.json/index.php?GrdSerie=#VAR#&FormatSortie=simple&FormatDate=iso&CdStationHydro=#CODE_STA#"
  PREV_URL = "https://www.vigicrues.gouv.fr/services/previsions.json/index.php?GrdSerie=#VAR#&FormatSortie=simple&FormatDate=iso&CdStationHydro=#CODE_STA#"
  ZICH_ROOT = ZichService::VIGICRUES_ROOT

  def get_observations code_station, variable
    url = OBS_URL.sub("#CODE_STA#", code_station)
                 .sub("#VAR#", variable == "height" ? "H" : "Q")
    response = RestClient.get url
    obs = JSON.parse response.body
    # last = obs["Serie"]["ObssHydro"][-1]
    return unless obs["Serie"] && obs["Serie"]["ObssHydro"]

    obs["Serie"]["ObssHydro"].append [(Time.zone.now + 2.hours).iso8601, nil]
    obs["Serie"]["ObssHydro"].select { |p| p[0] > Time.zone.now - 1.day }
                             .to_h
  end

  def get_previsions code_station, variable
    url = PREV_URL.sub("#CODE_STA#", code_station).sub("#VAR#", variable == "height" ? "H" : "Q")
    response = RestClient.get url
    obs = JSON.parse response.body
    return unless obs["Simul"] && obs["Simul"]["Prevs"]

    obs["Simul"]["Prevs"].index_by { |p| p.shift[0] }
  end

  def get_zich code_station
    File.exist? Rails.root.join ZICH_ROOT, code_station + ".xml"
  end
end
