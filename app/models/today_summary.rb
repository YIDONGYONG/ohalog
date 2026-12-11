# 今日のルーティン全体の状況（基本の4つ＋今日が対象の自分のルーティン）。
# 達成の割合は「できた」だけを数える。「今日は休む」は達成には入れないが、残りからは外す（責めないため）。
class TodaySummary
  ALMOST_PERCENT = 75

  def initialize(user, date: Date.current)
    @user = user
    @date = date
  end

  def total = routines.size + custom_routines.size
  def done = routines.count { |routine| achieved_ids.include?(routine.id) } + custom_routines.count { |custom| checked_ids.include?(custom.id) }
  def percent = total.zero? ? 0 : done * 100 / total
  # 今日やるものが1つ以上あって、全部できた（お祝いの演出に使う）
  def all_done? = total.positive? && done == total

  # まだ手をつけていない最初の1件（なければ nil）
  def next_item
    routines.find { |routine| routine.last_recorded_on != @date } ||
      custom_routines.find { |custom| !checked_ids.include?(custom.id) }
  end

  # :complete(全部できた) / :rested(残りはお休み) / :almost(あと少し) / :going(進行中) / :start(これから)
  def state
    return :complete if done == total
    return :rested unless next_item
    return :almost if percent >= ALMOST_PERCENT

    done.zero? ? :start : :going
  end

  private

  def routines = @routines ||= @user.routines.order(:category).to_a
  def custom_routines = @custom_routines ||= @user.custom_routines.in_order.select { |custom| custom.active_on?(@date) }

  def achieved_ids
    @achieved_ids ||= RoutineLog.where(routine_id: routines.map(&:id), recorded_on: @date, achieved: true).pluck(:routine_id).to_set
  end

  def checked_ids
    @checked_ids ||= CustomRoutineCheck.where(custom_routine_id: custom_routines.map(&:id), checked_on: @date).pluck(:custom_routine_id).to_set
  end
end
