require "rails_helper"

RSpec.describe Badge do
  def earned_keys(user) = described_class.for(user).select(&:earned?).map(&:key)

  it "記録のないユーザーは、何ももらえない" do
    user = User.create!(email: "b0@example.com", password: "password1", first_name: "a", last_name: "b")
    expect(earned_keys(user)).to be_empty
    expect(described_class.new(user).total).to eq(9)
  end

  it "サンプル記録のあるゲストは、回数・4つそろった日・レベル・目標のバッジをもらえる" do
    user = GuestAccount.create!
    keys = earned_keys(user)
    expect(keys).to include(:first_morning, :mornings_10, :all_four, :level_2, :vision_achieved)
    expect(keys).not_to include(:mornings_100, :level_5)
  end

  it "数日あいたあとに達成すると「また始めた朝」をもらえる" do
    user = User.create!(email: "b1@example.com", password: "password1", first_name: "a", last_name: "b")
    routine = user.routines.create!(category: :exercise, current_level: 1)
    today = Date.current
    routine.logs.create!(recorded_on: today - Badge::COMEBACK_GAP_DAYS - 2, achieved: true)
    expect(earned_keys(user)).not_to include(:comeback)

    routine.logs.create!(recorded_on: today, achieved: true)
    expect(earned_keys(user)).to include(:comeback)
  end

  it "休んだ（未達成）日の記録は、回数に数えない" do
    user = User.create!(email: "b2@example.com", password: "password1", first_name: "a", last_name: "b")
    routine = user.routines.create!(category: :exercise, current_level: 1)
    routine.logs.create!(recorded_on: Date.current, achieved: false)
    expect(earned_keys(user)).to be_empty
  end
end
