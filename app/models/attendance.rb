# 出席。1日1回。回数は連続ではなく通算で数える（休んでも減らない）。
class Attendance < ApplicationRecord
  belongs_to :user

  validates :attended_on, presence: true, uniqueness: { scope: :user_id }

  def self.check_in!(user, date: Date.current)
    user.attendances.find_or_create_by!(attended_on: date)
  end
end
