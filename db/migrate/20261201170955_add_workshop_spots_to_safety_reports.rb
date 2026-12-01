class AddWorkshopSpotsToSafetyReports < ActiveRecord::Migration[8.1]

  def change
    change_column_null :safety_reports, :booking_id, true
    add_reference :safety_reports, :workshop_spot, foreign_key: true
    add_index :safety_reports, [:workshop_spot_id, :reporter_id], unique: true
    add_column :safety_reports, :reviewed_at, :datetime
    add_column :safety_reports, :admin_note, :text

    # Every report is about exactly one booking or one workshop spot.
    add_check_constraint :safety_reports, "num_nonnulls(booking_id, workshop_spot_id) = 1",
                         name: "safety_report_has_one_subject"
  end
  
end
