class AddEndorsementsToFeedbacks < ActiveRecord::Migration[8.1]
  def change
    add_column :feedbacks, :endorsements, :string, array: true, null: false, default: []
  end
end