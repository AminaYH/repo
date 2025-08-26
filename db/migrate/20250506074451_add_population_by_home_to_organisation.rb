class AddPopulationByHomeToOrganisation < ActiveRecord::Migration[7.2]
  def change
    add_column :organisations, :population_by_home, :float
  end
end
