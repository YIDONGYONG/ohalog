# ひとこと日記。1日1件で、本人だけが読める。
class DiaryEntry < ApplicationRecord
  MAX_LENGTH = 100
  # ホームで思い出として見せる日。上から順に探して、最初に見つかった1件を出す
  MEMORIES = { one_year: 1.year, one_month: 1.month }.freeze

  Memory = Data.define(:key, :entry)

  belongs_to :user

  normalizes :body, with: ->(body) { body.to_s.squish }

  validates :body, presence: true, length: { maximum: MAX_LENGTH }
  validates :written_on, presence: true, uniqueness: { scope: :user_id }

  scope :newest_first, -> { order(written_on: :desc) }

  # 入力欄を出すのは、今日なにか1つできて、まだ書いておらず、「書かない」も選んでいないとき
  def self.prompt_due?(user, today: Date.current)
    user.diary_skipped_on != today && user.practiced_on?(today) && !user.diary_entries.exists?(written_on: today)
  end

  def self.memory_for(user, today: Date.current)
    MEMORIES.each do |key, ago|
      entry = user.diary_entries.find_by(written_on: today - ago)
      return Memory.new(key: key, entry: entry) if entry
    end
    nil
  end
end
