class CreateLocalisations < ActiveRecord::Migration[7.2]
  def up
    create_table :localisations do |t|
      t.float :latitude, null: false
      t.float :longitude, null: false
      t.references :localisable, polymorphic: true, null: false

      t.timestamps
    end

    say_with_time "Migrating existing Vehicle locations to Localisations" do
      Vehicle.find_each do |vehicle|
        next unless vehicle.location&.center.present?

        coords = vehicle.location.center.split " "
        next unless coords.size == 2

        longitude = coords[0].to_f
        latitude = coords[1].to_f

        Localisation.create!(
          latitude: latitude,
          longitude: longitude,
          localisable_type: "Vehicle",
          localisable_id: vehicle.id
        )
      end
    end
  end

  def down
    drop_table :localisations
  end
end
