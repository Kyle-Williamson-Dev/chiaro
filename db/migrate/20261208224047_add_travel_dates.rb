class AddTravelDates < ActiveRecord::Migration[8.1]
  def change
    add_column :profiles, :metro, :string
    add_index :profiles, :metro
    add_column :users, :trips_seen_at, :datetime

    create_table :trips do |t|
      t.references :user, null: false, foreign_key: true
      t.string :metro, null: false
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.string :note
      t.timestamps
    end
    add_index :trips, [:metro, :ends_on]
  end
end