module TinyGoalsHelper
  # 「起きたらすぐ、スクワットを1回する」の形にする
  def tiny_goal_sentence(routine) = t("tiny_goals.sentence", cue: t("tiny_goals.cues.#{routine.cue}"), step: routine.name)
end
