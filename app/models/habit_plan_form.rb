# SMART の質問フォーム。答えを受け取り、習慣(CustomRoutine)と計画(HabitPlan)をまとめて保存する。
# 必須は目標名だけ。
class HabitPlanForm
  include ActiveModel::Model

  ICON = "star"
  DEFAULT_REVIEW_DAYS = 30
  PLAN_FIELDS = [ *HabitPlan::TEXT_FIELDS, :daily_minutes, :starts_on, :review_on ].freeze

  attr_accessor :title, :weekdays, :time_of_day, *PLAN_FIELDS
  attr_reader :plan

  validates :title, presence: true, length: { maximum: CustomRoutine::NAME_MAX }

  # 保存済みの計画から、編集用のフォームを作る
  def self.for(plan)
    routine = plan.custom_routine
    new(plan.attributes.symbolize_keys.slice(*PLAN_FIELDS)
            .merge(title: routine.name, weekdays: routine.weekdays, time_of_day: routine.time_of_day), plan: plan)
  end

  def initialize(attributes = {}, plan: HabitPlan.new, today: Date.current)
    super(attributes)
    @plan = plan
    self.weekdays ||= CustomRoutine::WEEKDAYS
    self.time_of_day ||= "anytime"
    return if plan.persisted?

    self.starts_on ||= today
    self.review_on ||= today + DEFAULT_REVIEW_DAYS
  end

  def persisted? = plan.persisted?

  # 習慣と計画は、両方保存できたときだけ残る。成功なら true（失敗の理由は errors に入る）
  def save(user)
    return false unless valid?

    routine = plan.custom_routine || user.custom_routines.build(icon: ICON)
    new_plan = !plan.persisted?
    HabitPlan.transaction do
      routine.update!(name: title.to_s.strip, weekdays: weekdays, time_of_day: time_of_day, minutes: routine_minutes)
      plan.custom_routine = routine
      plan.update!(PLAN_FIELDS.index_with { |field| public_send(field).presence })
      # 最初の保存で8段階も作る（直したときは、本人が直した段階を勝手に上書きしない）
      RoutineLevel.generate_for!(plan) if new_plan
    end
    true
  rescue ActiveRecord::RecordInvalid => e
    e.record.errors.each { |error| errors.add(:base, error.full_message) }
    # 巻き戻したあとは「新しい計画」のままにして、フォームの送り先が変わらないようにする
    @plan = HabitPlan.new unless plan.persisted?
    false
  end

  private

  # 習慣の「目安の時間」は上限が短いので、超える分は持たせない
  def routine_minutes
    minutes = daily_minutes.to_i
    minutes if CustomRoutine::MINUTES_RANGE.cover?(minutes)
  end
end
