class CreatePlacemarks < ActiveRecord::Migration[7.2]
  def change
    create_table :placemarks do |t|
      t.float :latitude
      t.float :longitude
      t.references :organisation, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    add_reference :documents, :placemark, null: true, foreign_key: true
  end
end
