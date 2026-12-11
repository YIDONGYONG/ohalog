require "rails_helper"

RSpec.describe "バッジは、追加した習慣も数える" do
  let(:user) { User.create!(email: "pd@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:habit) { user.custom_routines.create!(name: "水を飲む", icon: "water") }

  def earned?(key) = Badge.for(user).find { |badge| badge.key == key }.earned?

  it "追加した習慣だけでも、はじめての1回と10回のバッジがもらえる" do
    habit.check!(Date.current)
    expect(earned?(:first_morning)).to be true
    expect(earned?(:mornings_10)).to be false

    (1..9).each { |i| habit.check!(Date.current - i) }
    expect(earned?(:mornings_10)).to be true
  end

  it "「最小だけ」の日も数える" do
    habit.check!(Date.current, kind: "minimum")
    expect(user.practiced_dates).to eq [ Date.current ]
  end

  it "同じ日に基本と追加の両方をしても、1日" do
    user.routines.create!(category: :reading, current_level: 1).record_achieved!
    habit.check!(Date.current)
    expect(user.practiced_dates).to eq [ Date.current ]
  end

  it "月間チャレンジにも数える" do
    today = Date.new(2026, 12, 20)
    (0..11).each { |i| habit.check!(today - i) }
    expect(MonthlyChallenge.new(user, today: today).current).to have_attributes(days: 12, earned?: true)
  end

  it "他の人の記録は数えない" do
    other = User.create!(email: "pd2@example.com", password: "password1", first_name: "c", last_name: "d")
    other.custom_routines.create!(name: "他人", icon: "leaf").check!(Date.current)
    expect(user.practiced_dates).to be_empty
  end
end
