# 「朝の庭」の植物の育ち具合。迎えた朝の数（User#mornings_count）だけで決まる。
# 迎えた朝は減らないので、休んでも段階は戻らない（育った木は消えない）。
class GardenGrowth
  # 段階と、その段階になる「迎えた朝の数」。小さい順に並べる
  STAGES = [
    { key: :seed,   from: 0 },
    { key: :sprout, from: 1 },
    { key: :leaf,   from: 7 },
    { key: :flower, from: 14 },
    { key: :tree,   from: 30 }
  ].freeze

  attr_reader :mornings

  def initialize(mornings)
    @mornings = mornings.to_i
  end

  # 今の段階（:seed / :sprout / :leaf / :flower / :tree）
  def stage = current[:key]

  # 次の段階（最後の段階なら nil）
  def next_stage = following&.fetch(:key)

  # 次の段階まで、あと何回の朝か（最後の段階なら nil）
  def mornings_to_next = following && (following[:from] - mornings)

  def last_stage? = following.nil?

  private

  def current = STAGES.reverse.find { |stage| mornings >= stage[:from] }

  def following = STAGES.find { |stage| stage[:from] > mornings }
end
