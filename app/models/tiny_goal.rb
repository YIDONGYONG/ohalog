# 質問3つの目標設定。「どんな習慣」「いちばん小さな一歩」「いつやる」を受け取り、自分のルーティンを1つ作る。
class TinyGoal
  include ActiveModel::Model

  # 習慣の種類とアイコン。名前と一歩の例は locale の tiny_goals.habits.<key>
  HABITS = {
    "exercise" => "walk", "reading" => "pen", "meditation" => "leaf",
    "writing" => "pen", "water" => "water", "other" => "star"
  }.freeze
  # きっかけと、そこから決まる時間帯。名前は locale の tiny_goals.cues.<key>
  CUES = { "wake" => "morning", "teeth" => "morning", "coffee" => "morning", "lunch" => "afternoon", "home" => "evening", "bed" => "evening" }.freeze

  # 決まった段階を順に進む習慣（習慣の種類 → CustomRoutine::PRESETS のキー）。一歩は自分で書かず、最初の段階から始める
  STAGED = { "water" => "water" }.freeze

  attr_accessor :habit, :step, :cue

  validates :habit, inclusion: { in: HABITS.keys, message: :blank }
  validates :step, presence: true, length: { maximum: CustomRoutine::NAME_MAX }, unless: :staged?
  validates :cue, inclusion: { in: CUES.keys, message: :blank }

  def initialize(attributes = {})
    super
    self.habit ||= HABITS.keys.first
    self.cue ||= CUES.keys.first
    self.step = step.to_s.strip
  end

  def staged? = STAGED.key?(habit)

  # 保存できたら作った CustomRoutine を、できなければ nil を返す（理由は errors に入る）
  def save(user)
    return unless valid?

    name = staged? ? I18n.t("tiny_goals.habits.#{habit}.label") : step
    routine = user.custom_routines.build(name: name, preset_key: STAGED[habit], icon: HABITS[habit], time_of_day: CUES[cue], cue: cue)
    return routine if routine.save

    routine.errors.each { |error| errors.add(:base, error.full_message) }
    nil
  end
end
