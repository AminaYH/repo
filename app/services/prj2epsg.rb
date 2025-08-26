# frozen_string_literal: true

# Service communication with layer-importer
class Prj2epsg
  BASE_URL = "http://prj2epsg.org/"
  SEARCH_URL = "#{BASE_URL}/search.json".freeze

  def get_epsg wkt
    response = query wkt
    epsg = JSON.parse response.body

    throw epsg if epsg["errors"].present?
    epsg["codes"].first
  end

  def get_epsg_with_details wkt
    epsg = get_epsg wkt

    response = RestClient.get epsg["url"]
    details = JSON.parse response.body
    details["url"] = epsg["url"]
    details
  end

  def get_epsg_details epsg
    code = epsg.to_s.split(":").last
    url = "#{BASE_URL}/epsg/#{code}.json"
    response = RestClient.get url
    details = JSON.parse response.body
    details["url"] = url
    details
  end

  private

  def query wkt
    RestClient.get SEARCH_URL, params: {exact: true, error: true, mode: "wkt", terms: wkt}
  end
end
