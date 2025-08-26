# frozen_string_literal: true

HealthBit.configure do |c|
  # DEFAULT SETTINGS ARE SHOWN BELOW
  c.success_text = "%<count> checks passed 🎉"
  c.headers = {
    "Content-Type" => "text/plain;charset=utf-8",
    "Cache-Control" => "private,max-age=0,must-revalidate,no-store"
  }
  c.success_code = 200
  c.fail_code = 500
  c.show_backtrace = !Rails.env.production?

  # c.add('Check name') do
  #   # Body check, should returns `true`
  #   true
  # end
end

HealthBit.add "Database" do
  ActiveRecord::Base.connection_pool.with_connection { |con| con.select_value("SELECT 1") == 1 }
end

HealthBit.add "Resque" do
  Resque.redis.ping == "PONG"
end

HealthBit.add "Rails cache" do
  Rails.cache.write "__health_bit__", "1", expires_in: 1.second
end

# HealthBit.add "Crontab" do
#   system "ps -C supercronic > /dev/null"
# end

# HealthBit.add "License" do
#   !Projections::License.expired?
# end

HealthBit.add "Layer importer" do
  http = Net::HTTP.new "layer-importer", 10_000
  http.open_timeout = 1
  http.read_timeout = 1
  response = http.request_get "/"
  response.is_a?(Net::HTTPSuccess) || response.code == "404"
end

HealthBit.add "Self" do
  http = Net::HTTP.new "localhost", 3_000
  http.open_timeout = 1
  http.read_timeout = 1
  response = http.request_get "/"
  response.is_a?(Net::HTTPSuccess) || response.code == "302"
end
