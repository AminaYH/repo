# frozen_string_literal: true

class AddDefaultCrisisCells < ActiveRecord::Migration[7.2]
  DEFAULT_CELLS = [
    {name: "Commandement de crise", icon: "chalkboard-teacher", color: "#8d5740"},
    {name: "Anticipation", icon: "lightbulb", color: "#9eb966"},
    {name: "Communication", icon: "mail-bulk", color: "#457389"},
    {name: "Sécurité", icon: "user-shield", color: "#5b9aa8"},
    {name: "Hébergement", icon: "house-user", color: "#c19b58"},
    {name: "Technique", icon: "tools", color: "#c19b58"}
  ].freeze

  def up
    Organisation.all.find_each do |organisation|
      DEFAULT_CELLS.each do |cell|
        c = CrisisCell.create! organisation:, name: cell[:name], color: cell[:color]
        c.fa_icon = cell[:icon]
        c.save!
      end
    end
    Action.update_all "crisis_cells = '[]'::jsonb"
  end
end
