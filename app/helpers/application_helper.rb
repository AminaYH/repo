# frozen_string_literal: true

module ApplicationHelper
  def errors_for object
    return if object.errors.none?

    content_tag :div, class: "alert alert-inpage alert-danger", role: "alert" do
      concat(
        content_tag(:div, class: "bold") do
          concat "#{pluralize object.errors.count,
                              "error"} empêche ce #{object.class.name.downcase} d'être enregistré:"
        end
      )
      concat(
        content_tag(:ul, class: "mb-0 list-group list-group-flush") do
          object.errors.full_messages.each do |msg|
            concat content_tag(:li, msg, class: "list-group-item list-group-item-danger")
          end
        end
      )
    end
  end

  def back_button link = :back
    content_tag :h2 do
      link_to link, class: "btn-back" do
        content_tag :i, "", class: "fas fa-arrow-right mirror"
      end
    end
  end

  def add_button text, link
    link_to link, class: "btn btn-dark" do
      content_tag(:i, "", class: "fas fa-plus") + content_tag(:i, " ") + content_tag(:span, text)
    end
  end

  def fa_icon_field form, method, options = {}
    default_options = {
      class: "btn btn-secondary icon-picker",
      role: "iconpicker",
      type: "button",
      data: {
        bs_toggle: "tooltip",
        iconpicker: true,
        iconpicker_search: true,
        iconpicker_search_text: "Search icons...",
        iconpicker_icon: form.object.send(method) || options[:default] || "fas fa-question",
        iconpicker_iconset: "fontawesome5",
        iconpicker_iconset_version: "5.15.4",
        iconpicker_placement: "bottom"
      }
    }

    merged_options = default_options.deep_merge options.except(:default)
    button_tag "abc", merged_options
  end

  def serialized_user user
    return unless user

    {
      id: user.id,
      username: user.username,
      isAdmin: user.admin?,
      isSuperAdmin: user.superadmin?
    }
  end

  def multi_organisation?
    params[:organisation_id] || (!current_user.superadmin? && @organisation) || current_user.superadmin?
  end

  def can_act_as_superadmin? organisation
    organisation &&
      (current_user.superadmin? ||
        (current_user.has_role?(:owner) &&
        current_user.organisation.children.include?(organisation))
      ) && organisation != current_user.organisation
  end

  def local_organisation_param
    return "" unless current_user.superadmin? && current_user.default_map

    "?oid=#{current_user.default_map.organisation.id}"
  end
end
