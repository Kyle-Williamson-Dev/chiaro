class CreateConnections < ActiveRecord::Migration[8.1]
  def change
    create_table :connections do |t|
      t.references :requester, null: false, foreign_key: { to_table: :users }
      t.references :recipient, null: false, foreign_key: { to_table: :users }
      t.integer :status, default: 0, null: false
      t.datetime :responded_at
      t.timestamps
    end

    # One connection per pair of people, whichever direction it started from.
    add_index :connections, "LEAST(requester_id, recipient_id), GREATEST(requester_id, recipient_id)",
              unique: true, name: "index_connections_on_pair"
  end
end
