class AddCueToCustomRoutines < ActiveRecord::Migration[8.1]
  def change
    # 「いつやるか」のきっかけ（起きたらすぐ など）。質問3つの目標設定で作った習慣だけが持つ
    add_column :custom_routines, :cue, :string
  end
end
