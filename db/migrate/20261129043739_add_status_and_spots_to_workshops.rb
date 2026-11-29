class AddStatusAndSpotsToWorkshops < ActiveRecord::Migration[8.1]
  def change
    add_column :workshops, :status, :integer, default: 0, null: false
    add_index :workshops, :status
    change_column_null :workshops, :title, false, "Untitled workshop"

    create_table :workshop_spots do |t|
      t.references :workshop, null: false, foreign_key: true
      t.references :photographer, null: false, foreign_key: { to_table: :users }
      t.integer :status, default: 0, null: false
      t.datetime :cancelled_at
      t.timestamps
    end
    add_index :workshop_spots, [:workshop_id, :photographer_id], unique: true
  end
end