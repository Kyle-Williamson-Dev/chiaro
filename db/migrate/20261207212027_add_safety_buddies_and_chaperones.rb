class AddSafetyBuddiesAndChaperones < ActiveRecord::Migration[8.1]
  def change
    create_table :safety_buddies do |t|
      t.references :booking, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :contact, null: false
      t.datetime :consent_confirmed_at, null: false
      t.string :token, null: false
      t.datetime :checked_in_at
      t.timestamps
    end
    add_index :safety_buddies, :token, unique: true
    add_index :safety_buddies, [:booking_id, :user_id], unique: true

    add_column :bookings, :chaperone, :boolean, null: false, default: false
    add_column :bookings, :chaperone_name, :string
    add_column :bookings, :chaperone_acknowledged_at, :datetime
  end
end