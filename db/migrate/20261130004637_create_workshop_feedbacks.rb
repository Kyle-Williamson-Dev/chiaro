class CreateWorkshopFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :workshop_feedbacks do |t|
      t.references :workshop_spot, null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.integer :rating, null: false
      t.text :comment, null: false
      t.string :credited_name
      t.timestamps
    end
    add_index :workshop_feedbacks, [:workshop_spot_id, :author_id], unique: true

    add_column :workshops, :completed_at, :datetime
  end
end