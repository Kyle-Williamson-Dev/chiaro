class AddBoundaries < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :boundaries, :jsonb, null: false, default: {}
    add_column :users, :boundaries_updated_at, :datetime
    add_column :bookings, :planned, :string, array: true, null: false, default: []
    add_column :bookings, :agreed_boundaries, :jsonb
  end
end