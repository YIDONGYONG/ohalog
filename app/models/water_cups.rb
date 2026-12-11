# 水の習慣の「何杯飲んだか」。目標の杯数はいまの段階で決まり、全部飲んだら今日の「できた」になる。
# 杯数は今日の分だけ持つ（日が変われば0から）。
class WaterCups
  # 習慣の種類ごとの、段階ごとの杯数（locale の custom_routines.preset_steps.<key> の文言とそろえる）
  TARGETS = {
    "lib_water"  => [ 1, 2, 4, 5, 6, 8 ],
    "water_goal" => [ 1, 2, 4, 5, 6, 8 ],
    "water"      => [ 3, 4, 5, 6, 8 ]
  }.freeze

  def initialize(routine)
    @routine = routine
  end

  def available? = TARGETS.key?(@routine.preset_key)

  def target = TARGETS.dig(@routine.preset_key, @routine.step - 1)

  def count(date = Date.current) = @routine.cups_on == date ? [ @routine.cups, target ].min : 0

  # 杯数を指定の値にする（足し算にしないので、二重に送られても増えすぎない）。
  # 目標に届いたら「できた」にし、減らして届かなくなったら取り消す（「最小だけできた」の記録は残す）
  def set!(number, date = Date.current)
    @routine.with_lock do
      value = number.to_i.clamp(0, target)
      @routine.update!(cups: value, cups_on: date)
      if value == target
        @routine.check!(date)
      else
        @routine.checks.where(checked_on: date, kind: "full").destroy_all
      end
    end
  end
end
