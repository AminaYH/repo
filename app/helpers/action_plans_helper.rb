# frozen_string_literal: true

module ActionPlansHelper
  def time_spent_in_words seconds, params = {}
    return if seconds.nil?

    time_periods_shown = params[:time_periods_shown] || 3
    use_short_names = true

    return "0 seconds" if seconds < 1

    short_name = {second: :sec, minute: :min, hour: :hr, day: :jr, week: :sem, year: :an}
    [[60, :second], [60, :minute], [24, :hour], [7, :day], [52, :week], [1000, :year]].filter_map do |count, name|
      next if seconds <= 0

      seconds, n = seconds.divmod count
      name = short_name[name] if use_short_names
      "#{n.to_i} #{name}".pluralize n.to_i if n.to_i.positive?
    end.last(time_periods_shown).reverse.join(" ")
  end
end
