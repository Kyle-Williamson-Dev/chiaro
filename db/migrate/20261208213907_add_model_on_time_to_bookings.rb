class AddModelOnTimeToBookings < ActiveRecord::Migration[8.1]
  def change
    add_column :bookings, :model_on_time, :boolean
  end
end