module TinyGoalsHelper
  # 「起きたらすぐ、スクワットを1回する」の形にする
  def tiny_goal_sentence(routine)
    key = routine.steps.available? ? "tiny_goals.staged_sentence" : "tiny_goals.sentence"
    t(key, cue: t("tiny_goals.cues.#{routine.cue}"), step: routine.todays_text)
  end
end
