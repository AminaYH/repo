# frozen_string_literal: true

# == Schema Information
#
# Table name: layer_style_rules
#
#  id              :bigint           not null, primary key
#  filters         :jsonb
#  name            :string           not null
#  style           :jsonb
#  symbolizer_args :jsonb
#  time_field      :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  layer_style_id  :bigint           not null
#
# Indexes
#
#  index_layer_style_rules_on_layer_style_id  (layer_style_id)
#
# Foreign Keys
#
#  fk_rails_...  (layer_style_id => layer_styles.id)
#
class LayerStyleRule < ApplicationRecord
  validates :name, presence: true, uniqueness: {scope: :layer_style_id}
  include IconUploadable
  include RequiredAttributes
  belongs_to :layer_style, inverse_of: :rules, touch: true

  def png_icon_name_for period
    "#{icon_name_for period}.png"
  end

  def png_icon_name
    original_name = icon_name
    return if original_name.blank?

    "#{icon_name.gsub(/.svg$/, "")}.png"
  end

  def icon_name_for period
    original_name = icon_name
    return if original_name.blank?

    result = [layer_style.layer.layers, File.basename(icon_name, ".*")]
    result << rule_suffix if rule_suffix.present?
    result << period_suffix(period)
    result.compact.join "_"
  end

  def icon_name
    icon.try(:filename).try(:to_s) || layer_style.layer.icon.filename.to_s
  end

  private

  def rule_suffix
    name.parameterize
  end

  def period_suffix period
    if period.is_a? TimeInterval
      Integer(period.from).negative? ? LayerStyle::FUNCTIONAL_ICON_SUFFIX : period.from
    else
      period || ""
    end
  end
end
