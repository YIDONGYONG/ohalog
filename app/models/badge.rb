# 到達の記録として、自動でもらえるバッジ。
# 「もらえた」ことだけを見せる設計。連続日数など、途切れると失う条件は使わない（休んでも消えない）。
# 既にある記録から毎回計算するので、保存先（テーブル）は持たない。
class Badge
  # 迎えた朝の回数（User#mornings_count）が、この数に達したらもらえる
  MORNING_MILESTONES = { first_morning: 1, mornings_10: 10, mornings_30: 30, mornings_100: 100 }.freeze
  # ユーザーのレベルが、この数に達したらもらえる
  LEVEL_MILESTONES = { level_2: 2, level_5: 5 }.freeze
  # 最後の達成から、この日数以上あいてから戻ってきたら「また始めた朝」
  COMEBACK_GAP_DAYS = 3

  Item = Data.define(:key, :earned) do
    def earned? = earned
  end

  # ユーザーの全バッジ（もらえたかどうか付き）を、表示順で返す
  def self.for(user)
    new(user).items
  end

  def initialize(user)
    @user = user
  end

  def items
    keys.map { |key| Item.new(key: key, earned: earned_keys.include?(key)) }
  end

  def earned_count = items.count(&:earned?)

  def total = keys.size

  private

  def keys
    MORNING_MILESTONES.keys + %i[all_four comeback] + LEVEL_MILESTONES.keys + %i[vision_achieved]
  end

  def earned_keys
    @earned_keys ||= begin
      earned = MORNING_MILESTONES.select { |_, count| mornings >= count }.keys
      earned += LEVEL_MILESTONES.select { |_, level| @user.level >= level }.keys
      earned << :all_four if all_four_day?
      earned << :comeback if comeback?
      earned << :vision_achieved if @user.visions.where.not(achieved_at: nil).exists?
      earned
    end
  end

  def mornings = achieved_dates.size

  def achieved_dates
    @achieved_dates ||= @user.routine_logs.where(achieved: true).distinct.order(:recorded_on).pluck(:recorded_on)
  end

  # 4つのルーティンを、同じ日にすべて達成した日がある
  def all_four_day?
    @user.routine_logs.where(achieved: true).group(:recorded_on)
         .having("COUNT(*) >= ?", Routine.categories.size).count.any?
  end

  # 数日あいたあと、また達成した日がある
  def comeback?
    achieved_dates.each_cons(2).any? { |before, after| (after - before) > COMEBACK_GAP_DAYS }
  end
end
