class AddScheduleToBookings < ActiveRecord::Migration[8.1]
  def change
    add_column :bookings, :starts_at, :datetime
    add_column :bookings, :ends_at, :datetime
    add_column :bookings, :time_zone, :string, null: false, default: "Mountain Time (US & Canada)"
    add_column :bookings, :location, :string
  end
end
