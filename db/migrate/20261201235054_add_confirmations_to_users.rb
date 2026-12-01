class AddConfirmationsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :age_confirmed_at, :datetime
    add_column :users, :feedback_commitment_at, :datetime
  end
end