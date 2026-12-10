class AddLocaleToUsers < ActiveRecord::Migration[8.1]
  # 通知を、本人が使っている言語で送るため
  def change
    add_column :users, :locale, :string
  end
end
