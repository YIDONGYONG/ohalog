# 習慣カードの表示データ。基本の4つ(Routine)と自分で選んだ習慣(CustomRoutine)は保存の仕方が違うので、
# ここで同じ形にそろえて、画面は habits/_card ひとつだけで描く。
#   state: :todo(まだ) / :done(できた) / :rested(休むと記録した) / :off(やらない曜日)
class HabitCard
  include Rails.application.routes.url_helpers
  include ActionView::RecordIdentifier

  attr_reader :record, :fresh

  def self.for(record, **options)
    (record.is_a?(Routine) ? Basic : Custom).new(record, **options)
  end

  def initialize(record, fresh: false, message: nil, notice: nil)
    @record = record
    @fresh = fresh
    @message = message
    @notice = notice
  end

  def id = dom_id(record)
  def pending? = state == :todo
  def done? = state == :done

  # 下の項目は、ない種類のカードでは nil
  attr_reader :message, :notice
  def cue_label = nil
  def plan_path = nil
  def edit_path = nil
  def remaining_count = nil
  def next_step = nil

  private

  def t(...) = I18n.t(...)

  # 基本の4つ（運動・瞑想・読書・1日の計画）。レベルは週ごとの判定で上がる
  class Basic < HabitCard
    def tone = record.category
    def name = record.category_label
    def headline = record.goal
    def details = [ t("routines.level_short", level: record.current_level, max: Routine::MAX_LEVEL) ]
    def timer_key = record.category
    def timer_seconds = (record.timer_seconds if record.activity[:kind] == :timer)

    def state
      return :todo unless record.recorded_today?

      today_log && !today_log.achieved && !fresh ? :rested : :done
    end

    def minimum? = done? && today_log.present? && !today_log.completed_fully

    def timer_url(_back_to) = activity_logs_path
    def check_path(kind, _back_to) = activity_logs_path(activity_log: { activity_key: record.category, kind: kind })
    def undo_path(back_to) = undo_routine_path(record, back_to: back_to)
    def minimum_hint = t("home.minimum_hint")

    private

    def today_log = record.logs.find_by(recorded_on: Date.current)
  end

  # 自分で選んだ習慣
  class Custom < HabitCard
    def tone = "planning"
    def name = record.name
    def headline = record.todays_text
    def timer_key = record.timer_key
    def timer_seconds = record.timer_seconds
    def cue_label = (t("tiny_goals.cues.#{record.cue}") if record.cue)
    def plan_path = (habit_plan_path(record.habit_plan) if record.habit_plan)
    def edit_path = edit_custom_routine_path(record)

    def details
      [ step_label,
        (record.habit_plan&.behavior.presence unless steps.available?),
        (t("custom_routines.minutes_label", count: record.minutes) if record.minutes && !steps.available?),
        (t("custom_routines.times_of_day.#{record.time_of_day}") unless record.time_of_day == "anytime" || record.cue),
        (record.weekdays.map { |wday| t("custom_routines.weekday_names")[wday] }.join("・") unless record.every_day?),
        (ApplicationController.helpers.deadline_text(record.deadline_on) if record.deadline_on) ].compact
    end

    def state
      return :done if record.checked_on?

      record.active_on? ? :todo : :off
    end

    def minimum? = done? && record.checks.find_by(checked_on: Date.current)&.minimum? || false
    def remaining_count = (steps.remaining_for_next if steps.more_steps? && !steps.ready_for_next?)

    # 十分できたら勧める、次の段階（押すかどうかは本人しだい）
    def next_step
      return unless steps.ready_for_next?

      note = record.goal_preset? ? t("goals.ready", step: steps.texts[steps.current]) : t("custom_routines.ready_note", count: steps.checks_count)
      { note: note, path: step_custom_routine_path(record, direction: "next", from: steps.current, back_to: back_to_param) }
    end

    def timer_url(back_to) = check_custom_routine_path(record, back_to: back_to)
    def check_path(kind, back_to) = check_custom_routine_path(record, kind: kind, back_to: back_to)
    def undo_path(back_to) = uncheck_custom_routine_path(record, back_to: back_to)
    def minimum_hint = steps.own_levels? ? t("habit_levels.minimum", action: record.levels[steps.current - 1].minimum_action) : t("home.minimum_hint")

    # next_step の戻り先
    attr_accessor :back_to_param

    private

    def steps = @steps ||= record.steps

    def step_label
      return t("habit_levels.step", number: steps.current) if steps.own_levels?

      t("home.step", step: steps.current, max: steps.max) if steps.available?
    end
  end
end
