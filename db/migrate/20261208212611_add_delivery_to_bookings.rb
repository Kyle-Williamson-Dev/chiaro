class AddDeliveryToBookings < ActiveRecord::Migration[8.1]
  def change
    add_column :bookings, :delivery_due_on, :date
    add_column :bookings, :delivered_at, :datetime
    add_column :bookings, :gallery_url, :string
    add_column :bookings, :delivery_seen_at, :datetime
  end
end