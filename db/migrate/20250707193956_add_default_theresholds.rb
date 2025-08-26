class AddDefaultTheresholds < ActiveRecord::Migration[7.2]
  def change
        
    AlertThreshold.create!(name: "Jaune", color:"yellow")
    AlertThreshold.create!(name: "Orange", color:"orange")
    AlertThreshold.create!(name: "Rouge", color:"red")
  end
end
