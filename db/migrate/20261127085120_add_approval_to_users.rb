class AddApprovalToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :approval_status, :integer, default: 0, null: false
    add_column :users, :portfolio_url, :string
    add_column :users, :application_note, :text
    add_column :users, :approved_at, :datetime
    add_index :users, :approval_status

    reversible do |dir|
      dir.up { execute "UPDATE users SET approval_status = 1, approved_at = NOW()" }
    end
  end
end
