# frozen_string_literal: true

class OpenmeteoService
  WEATHER_URL = "https://api.open-meteo.com/v1/forecast?latitude=#LAT#&longitude=#LON#&hourly=temperature_2m,apparent_temperature,rain,weather_code,cloud_cover&forecast_days=3&models=meteofrance_seamless"
  WEATHER_GLYPHS = JSON.parse File.read "./config/weather_glyphs.json"

  def self.get_daily_weather lat, lon
    url = WEATHER_URL.sub("#LAT#", lat).sub("#LON#", lon)
    res = RestClient.get url
    res = JSON.parse res.body
    h_morning = 6
    h_afternoon = 13
    h_evening = 20

    res = res["hourly"]

    yday = Time.zone.now.yday
    ret = res["time"].each_with_index.map do |t, idx|
      timestep = DateTime.strptime(t, "%Y-%m-%dT%H:%M").to_time.in_time_zone
      part = nil
      if timestep.yday == yday && timestep.hour >= h_morning && timestep.hour < h_afternoon
        part = "d0"
      elsif timestep.yday == yday && timestep.hour >= h_afternoon && timestep.hour < h_evening
        part = "d05"
      elsif timestep.yday == (yday + 1) && timestep.hour >= h_morning && timestep.hour < h_evening
        part = "d1"
      elsif timestep.yday == (yday + 2) && timestep.hour >= h_morning && timestep.hour < h_evening
        part = "d2"
      end
      {
        part:,
        temperature: res["apparent_temperature"][idx],
        weather: res["weather_code"][idx],
        rain: res["rain"][idx]
      }
    end

    ret = ret.group_by { |v| v[:part] }
             .reject { |k, _v| k.nil? }
             .map do |k, v|
      [
        k,
        {
          temperature: (v.sum { |t| t[:temperature] } / v.length).round(0),
          weather: WEATHER_GLYPHS[v.max { |w| w[:weather] }[:weather].to_s]["day"]["image"],
          rain: v.sum { |r| r[:rain] }
                 .round(1)
        }
      ]
    end
    ret.to_h
  end
end
