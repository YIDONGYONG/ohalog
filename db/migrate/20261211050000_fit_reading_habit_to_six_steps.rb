# 読書の習慣が8段階から6段階になったので、7・8段階目の人はいちばん上（6）にする
class FitReadingHabitToSixSteps < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE custom_routines SET step = 6 WHERE preset_key = 'reading_goal' AND step > 6"
  end

  # 元の段階は分からないので、戻さない
  def down; end
end
