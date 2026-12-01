class CreatePortfolioImages < ActiveRecord::Migration[8.1]
  def change
    create_table :portfolio_images do |t|
      t.references :profile, null: false, foreign_key: true
      t.boolean :preview, default: false, null: false
      t.integer :position, default: 0, null: false
      t.timestamps
    end
    add_index :portfolio_images, [:profile_id, :position]
  end
end