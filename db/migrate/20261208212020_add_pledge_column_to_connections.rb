class AddPledgeColumnToConnections < ActiveRecord::Migration[8.1]
  def change
    add_column :connections, :boundaries_pledged_at, :datetime, if_not_exists: true
  end
end