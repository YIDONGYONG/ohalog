# 習慣ごとの回数バッジ（基本の運動・瞑想・読書・1日の計画と、自分で追加した習慣）。はじめての1回と、5回ごとに100回まで。
# 回数は「達成した日数」（休んでも減らない）。既にある記録から毎回計算するので、テーブルは持たない。
class CategoryBadge
  STEP = 5
  MAX_COUNT = 100
  MILESTONES = [ 1, *STEP.step(MAX_COUNT, STEP) ].freeze

  # 追加した習慣の色（ルーティン一覧の行と同じ）
  CUSTOM_TONE = "planning"

  # category は色の切り替えに使う。name は追加した習慣の名前（基本の4つは nil）
  Progress = Data.define(:category, :count, :name) do
    def initialize(category:, count:, name: nil) = super
    def label = name || Routine::CATEGORY_LABELS.fetch(category)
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

  # 基本の4カテゴリ（定義の順）のあとに、追加した習慣（一覧の順）を返す
  def self.for(user)
    basic(user) + custom(user)
  end

  def self.basic(user)
    counts = RoutineLog.joins(:routine).where(achieved: true, routines: { user_id: user.id }).group("routines.id").count
    ids = user.routines.pluck(:category, :id).to_h
    Routine.categories.keys.map { |category| Progress.new(category: category, count: counts.fetch(ids[category], 0)) }
  end

  def self.custom(user)
    routines = user.custom_routines.in_order.to_a
    counts = CustomRoutineCheck.where(custom_routine_id: routines.map(&:id)).group(:custom_routine_id).count
    routines.map { |routine| Progress.new(category: CUSTOM_TONE, count: counts.fetch(routine.id, 0), name: routine.name) }
  end
  private_class_method :basic, :custom
end
