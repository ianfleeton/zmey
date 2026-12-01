class CreateNotFoundPaths < ActiveRecord::Migration[8.1]
  def change
    create_table :not_found_paths do |t|
      t.string :path, null: false
      t.integer :hit_count, null: false, default: 0
      t.string :last_referer
      t.datetime :last_seen_at, null: false
      t.timestamps
    end
    add_index :not_found_paths, :path, unique: true
    add_index :not_found_paths, :last_seen_at
  end
end
