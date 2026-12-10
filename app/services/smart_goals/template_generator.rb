module SmartGoals
  # AI を使わずに、目標を8段階に分ける。1〜7段階は習慣の種類ごとのひな形（locale: habit_levels.<種類>）、
  # 8段階目は本人が書いた最終目標そのもの。
  class TemplateGenerator
    # 目標の文から習慣の種類を判断する。上から順に調べ、どれにも当たらなければ other
    KEYWORDS = {
      "prayer" => /祈|礼拝|聖書|pray|bible/i,
      "meditation" => /瞑想|呼吸|マインドフル|meditat|breath|mindful/i,
      "study" => /勉強|学習|英語|単語|資格|study|learn|vocab|exam/i,
      "exercise" => /運動|筋トレ|スクワット|腕立て|ジョギング|ランニング|走|歩|散歩|ストレッチ|ヨガ|exercise|workout|squat|push-?up|jog|run|walk|stretch|yoga/i,
      "writing" => /日記|書く|ノート|journal|diary|write/i,
      "reading" => /読書|本|読|read|book/i
    }.freeze
    # 段階ごとの目安の時間（分）。本人が使える時間より長くはしない
    MINUTES = [ 1, 1, 2, 3, 5, 10, 15 ].freeze
    # この段階からは、本人が書いた「忙しい日の最小の行動」を使う（それより前は、もっと小さい行動にする）
    OWN_MINIMUM_FROM = 4

    def initialize(plan)
      @plan = plan
      @goal = plan.custom_routine.name
    end

    # RoutineLevel に渡せる8件
    def call
      templates = I18n.t("habit_levels.types.#{type}")
      steps = templates.each_with_index.map do |template, index|
        action = format(template[:action], goal: @goal)
        level(index + 1, action, minimum: format(template[:minimum], goal: @goal), minutes: capped(MINUTES[index]))
      end
      steps << final_level(steps.last[:minimum_action])
    end

    def type
      text = "#{@goal} #{@plan.behavior}"
      KEYWORDS.find { |_, pattern| text.match?(pattern) }&.first || "other"
    end

    private

    def level(number, action, minimum:, minutes:, condition: nil)
      own = @plan.minimum_action.presence if number >= OWN_MINIMUM_FROM
      { level_number: number, action_title: action, action_description: I18n.t("habit_levels.descriptions")[number - 1],
        minimum_action: own || minimum, estimated_minutes: minutes, target_value: minutes, target_unit: minutes && I18n.t("habit_levels.minute_unit"),
        completion_condition: condition || I18n.t("habit_levels.condition", action: action).truncate(RoutineLevel::TEXT_MAX) }
    end

    def final_level(fallback_minimum)
      level(RoutineLevel::COUNT, @plan.behavior.presence || @goal, minimum: fallback_minimum, minutes: @plan.daily_minutes, condition: @plan.measure.presence)
    end

    def capped(minutes) = @plan.daily_minutes ? [ minutes, @plan.daily_minutes ].min : minutes
  end
end
