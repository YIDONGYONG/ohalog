# 目標の1段階。1つの目標は、必ず1〜8の8段階をまとめて持つ。
class RoutineLevel < ApplicationRecord
  COUNT = Routine::MAX_LEVEL
  NUMBERS = (1..COUNT).to_a.freeze
  TEXT_MAX = 100

  belongs_to :custom_routine

  validates :level_number, inclusion: { in: NUMBERS }, uniqueness: { scope: :custom_routine_id }
  validates :action_title, :minimum_action, presence: true, length: { maximum: TEXT_MAX }
  validates :completion_condition, length: { maximum: TEXT_MAX }
  validates :target_value, numericality: { greater_than: 0 }, allow_nil: true
  validates :estimated_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  # 計画の内容から8段階を作る（すでにあれば作り直す）。いまいる段階の番号は変えない
  def self.generate_for!(plan)
    replace_all!(plan.custom_routine, SmartGoals::TemplateGenerator.new(plan).call)
  end

  # 8段階をまとめて入れ替える。1つでも不備があれば何も変えない。過去の記録は段階の番号で持つので残る
  def self.replace_all!(routine, attributes_list)
    list = attributes_list.map { |attributes| attributes.to_h.symbolize_keys }
    raise ArgumentError, "段階は1〜#{COUNT}をそろえてください" unless list.map { |a| a[:level_number].to_i }.sort == NUMBERS

    routine.with_lock do
      routine.levels.delete_all
      list.each { |attributes| routine.levels.create!(attributes) }
    end
  end
end
