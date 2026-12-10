# AI（または定型文）が書いた文章は言語ごとに持つ。言語を切り替えたあと、前の言語の文章が残らないように
class AddLocaleToAiTexts < ActiveRecord::Migration[8.1]
  def change
    add_column :coach_messages, :locale, :string, null: false, default: "ja"
    add_index :coach_messages, %i[user_id for_date locale], unique: true
    remove_index :coach_messages, column: %i[user_id for_date], unique: true

    add_column :weekly_insights, :locale, :string, null: false, default: "ja"
    add_index :weekly_insights, %i[user_id week_start locale], unique: true
    remove_index :weekly_insights, column: %i[user_id week_start], unique: true
  end
end
