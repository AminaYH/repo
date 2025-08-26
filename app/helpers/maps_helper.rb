# frozen_string_literal: true

module MapsHelper
  # Checks if the current page is a map display page.
  #
  # @return [Boolean] true if the current page is a map page, false otherwise.
  def map_page?
    %w[maps].include?(controller_name) && %w[show latest].include?(action_name)
  end

  def secure_link_md5 function, layer, ip
    secret = ENV.fetch "SECURE_LINK", "secret"
    Digest::MD5.base64digest(function + layer + ip + secret).tr("+/", "-_").gsub("==", "")
  end

  def map_slug_path map
    "#{maps_path}/#{map.slug}"
  end

  
end
