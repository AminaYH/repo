# frozen_string_literal: true

module EventsHelper
  def event_icon event
    content_tag :i, "", class: event.icon, style: "color: #{event.icon_color}"
  end

  def event_details event
    case event.class.to_s
      when "Event::ForecastBulletin"
        forecast_bulletin_details event
      when "Event::FeatureResultOverride"
        feature_result_override_details event
      else
        event.details || event.class
    end
  end

  def forecast_bulletin_details event
    html = "#{event.details["forecastable_model"]} - #{event.details["name"]}"
    html << registering_result(event) if event.details["result_registering"]
    html.html_safe
  end

  def registering_result event
    evaluated_by = ResultRegistering.find(event.details["result_registering"]["id"]).layer_feature_evaluator
    link_to "#{t "evaluator"}: #{t evaluated_by.class.to_s}",
            result_registering_url(event.details["result_registering"]["id"]),
            class: "pull-right"
  end

  def feature_result_override_details event
    event.details
    "#{event.details["feature_type_name"]} - #{event.details["feature_name"]}
    #{content_tag :span, class: "pull-right" do
      %(
        #{feature_state_pill event.details["was_functional"], event.details["old_status_timespan"]}
         →
        #{feature_state_pill event.details["is_functional"], event.details["new_status_timespan"]}
      )
      .html_safe
    end}".html_safe
  end

  def feature_state_pill is_functional, timespan, is_new_state = false
    return feature_functional_pill is_new_state if is_functional

    background_color = timespan ? LayerStyle.period_color(TimeInterval.new(from: timespan)) : "#CCC"
    color = Color::RGB.from_html(background_color).brightness > 0.5 ? "#000" : "#FFF"
    content_tag :span,
                class: "badge badge-pill",
                style: "background-color: #{background_color}; color: #{color}; width: 7em",
                title: (is_new_state ? t("new_state") : t("old_state")) do
      t "dysfunctional_in", count: timespan, time_unit: "h"
    end
  end

  def feature_functional_pill is_new_state = false
    style = "background-color: #{LayerStyle::LEGEND_FUNCTIONNAL_COLOR}; color: #000; width: 7em"
    content_tag :span,
                class: "badge badge-pill",
                style:,
                title: (is_new_state ? t("new_state") : t("old_state")) do
      t "functional"
    end
  end

  def decode_checklist checklist_row
    site, date, details = checklist_row.details.split "|"
    date = DateTime.parse date
    details = details.split(",").map { |l| l.split(":").map(&:strip)[0, 2] }
                     .filter { |a| a.count == 2 }
                     .to_h
    [site, date, details]
  end

  def bool_icon bool
    title = ""
    is_new = false
    if bool.is_a?(String) && bool.include?("*")
      is_new = true
      title = bool.split("*")[1].gsub(/[\(\)]/, "").strip
      bool = bool.split("*")[0]
    end

    content = if bool == false || bool.nil? || bool.to_s.strip.downcase == "false"
                content_tag(
                  :i,
                  class: "fas fa-times-circle mt-1",
                  style: "color: red; display: block; text-align: center"
                ) do
                  " "
                end
              else
                content_tag :i,
                            class: "fas fa-check-circle mt-1",
                            style: "color: green; display: block; text-align: center" do
                  " "
                end
              end

    if is_new
      content_tag(:div, class: "new-value", title:) { content }
    else
      content_tag(:div) { content }
    end
  end

  def wrap_new value
    title = ""
    is_new = false
    if value.is_a?(String) && value.include?("*")
      is_new = true
      title = value.split("*")[1].gsub(/[\(\)]/, "").strip
      value = value.split("*")[0]
    end

    if is_new
      content_tag(:div, class: "new-value", title:) { value }
    else
      content_tag(:div) { value }
    end
  end

  def date_format date
    return l date, format: :short if date.hour.positive? || date.minute.positive?

    l date, format: "%d/%m"
  end

  def date date
    date_format date
  rescue StandardError
    begin
      date_format DateTime.parse(date.to_s)
    rescue Date::Error
      date
    end
  end
end
