# frozen_string_literal: true

class Rename < ActiveRecord::Migration[7.2]
  def change
    rename_column :actions, :type, :action_type

    Action.where(action_type: nil).find_each do |a|
      a.update_column :action_type, "staff" if a[:title].downcase.include? "personnel"
      a.update_column :action_type, "asset" if a[:title].downcase.include? "matériel"
      a.update_column :action_type, "authorization" if a[:title].downcase.include? "authorisations"
      a.update_column :action_type, "message" if a[:title].downcase.include? "message"
      a.update_column :action_type, "refuge" if a[:title].downcase.include? "refuge"
      a.update_column :action_type, "stock" if a[:title].downcase.include? "stockage"
      a.update_column :action_type, "document" if a[:title].downcase.include? "document"
    end
  end
end
