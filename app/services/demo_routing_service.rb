class DemoRoutingService
  def self.demo_running? organisation
    redis = Redis.new
    redis.get("vehicle_broadcast_stop:#{organisation.id}") == "false"
  end

  def self.start_demo organisation
    redis = Redis.new

    if redis.get("vehicle_broadcast_stop:#{organisation.id}") == "false"
      render json: {message: "already started", demo_running: true}
      return
    end

    redis.set "vehicle_broadcast_stop:#{organisation.id}", "false"

    env = {
      "ORGANISATION_ID" => organisation.id.to_s,
      "BUNDLE_GEMFILE" => Rails.root.join("Gemfile").to_s,
      "RAILS_ENV" => Rails.env
    }
    cmd = "bundle exec rake vehicle:simulate"

    pid = spawn env, cmd, chdir: Rails.root.to_s, out: "/dev/null", err: "/dev/null"
    Process.detach pid
    redis.set "vehicle_simulation_pid:#{organisation.id}", pid
  end

  def self.stop_demo organisation
    redis = Redis.new
    redis.set "vehicle_broadcast_stop:#{organisation.id}", "true"
    Resque.queues.each do |queue_name|
      jobs = Resque.peek queue_name, 0, Resque.size(queue_name)

      jobs.each do |job|
        Resque.dequeue "VehicleBroadcastJob" if job["class"] == "VehicleBroadcastJob"
      end
    end
    pid = redis.get("vehicle_simulation_pid:#{organisation.id}")&.to_i
    return unless pid

    begin
      Process.kill "TERM", pid
      redis.del "vehicle_simulation_pid:#{organisation.id}"
    rescue Errno::ESRCH
      redis.del "vehicle_simulation_pid:#{organisation.id}"
    end
  end
end
