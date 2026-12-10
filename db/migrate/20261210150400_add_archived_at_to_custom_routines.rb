class AddArchivedAtToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    # 削除せずにしまっておくための日時。空なら使用中
    add_column :custom_routines, :archived_at, :datetime
  end
end
