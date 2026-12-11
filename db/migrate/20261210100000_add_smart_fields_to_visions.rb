# 目標を SMART で考えるための項目（どれも任意。書かなくても目標は作れる）。
#   S(具体的)=title/content、T(期限)=target_date はすでにあるので、M・A・R を足す
class AddSmartFieldsToVisions < ActiveRecord::Migration[8.1]
  def change
    add_column :visions, :measure, :string      # M: 何ができたら達成か
    add_column :visions, :first_step, :string   # A: 無理なく始める最初の一歩
    add_column :visions, :reason, :string       # R: なぜ大切か
  end
end
