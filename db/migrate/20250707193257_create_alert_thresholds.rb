class CreateAlertThresholds < ActiveRecord::Migration[7.2]
  def change
    create_table :alert_thresholds do |t|
      t.string :name
      t.string :color

      t.timestamps
    end
  end
end
