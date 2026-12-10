class AddGoogleUidToUsers < ActiveRecord::Migration[8.1]
  def change
    # Google アカウントを一意に示す ID（sub）。Google でログインしない人は空
    add_column :users, :google_uid, :string
    add_index :users, :google_uid, unique: true
  end
end
