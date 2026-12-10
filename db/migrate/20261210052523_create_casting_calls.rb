class CreateCastingCalls < ActiveRecord::Migration[8.1]
  def change
    create_table :casting_calls do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description, null: false
      t.string :metro, null: false
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.integer :kind, null: false, default: 0
      t.integer :spots, null: false, default: 1
      t.integer :rate_cents, null: false
      t.integer :rate_unit, null: false, default: 0
      t.string :planned, array: true, null: false, default: []
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    add_index :casting_calls, [:status, :metro, :ends_on]

    create_table :call_applications do |t|
      t.references :casting_call, null: false, foreign_key: true
      t.references :applicant, null: false, foreign_key: { to_table: :users }
      t.text :note
      t.integer :status, null: false, default: 0
      t.datetime :boundaries_pledged_at
      t.references :booking, foreign_key: true
      t.timestamps
    end
    add_index :call_applications, [:casting_call_id, :applicant_id], unique: true

    add_column :bookings, :rate_cents, :integer
    add_column :bookings, :rate_unit, :integer
    add_reference :bookings, :casting_call, foreign_key: true
  end
end