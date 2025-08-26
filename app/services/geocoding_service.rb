# frozen_string_literal: true

module GeocodingService
  module_function

  BASE_URL = "https://api-adresse.data.gouv.fr/search/"

  def geocode q
    url_params = {q:}.to_query
    RestClient::Request.execute(
      method: :get,
      url: "#{BASE_URL}?#{url_params}",
      headers: {"Content-Type" => "application/json"},
      payload: {q:}.to_json
    )
  end
end
