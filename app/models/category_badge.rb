# カテゴリ（運動・瞑想・読書・1日の計画）ごとの回数バッジ。はじめての1回と、5回ごとに100回まで。
# 回数は「達成した日数」（休んでも減らない）。既にある記録から毎回計算するので、テーブルは持たない。
class CategoryBadge
  STEP = 5
  MAX_COUNT = 100
  MILESTONES = [ 1, *STEP.step(MAX_COUNT, STEP) ].freeze

  Progress = Data.define(:category, :count) do
    def label = Routine::CATEGORY_LABELS.fetch(category)
    def earned?(milestone) = count >= milestone
    def earned_count = MILESTONES.count { |milestone| earned?(milestone) }
    # いちばん新しくもらったバッジ（まだなら nil）
    def latest = MILESTONES.reverse.find { |milestone| earned?(milestone) }
    # 次の目標（全部もらったら nil）
    def next_milestone = MILESTONES.find { |milestone| !earned?(milestone) }
    # 次のバッジまでの進み具合（%）。前のバッジからの区間で見る
    def percent
      return 100 unless next_milestone

      from = latest || 0
      (count - from) * 100 / (next_milestone - from)
    end
  end

  # 4カテゴリ分を、定義の順で返す
  def self.for(user)
    counts = RoutineLog.joins(:routine).where(achieved: true, routines: { user_id: user.id }).group("routines.id").count
    ids = user.routines.pluck(:category, :id).to_h
    Routine.categories.keys.map { |category| Progress.new(category: category, count: counts.fetch(ids[category], 0)) }
  end
end
