require "rails_helper"

RSpec.describe CategoryBadge do
  let(:user) { User.create!(email: "cb@example.com", password: "password1", first_name: "a", last_name: "b") }

  def achieve(category, count, achieved: true)
    routine = user.routines.find_or_create_by!(category: category) { |r| r.current_level = 1 }
    start = Date.current - 200 - routine.logs.count
    count.times { |i| routine.logs.create!(recorded_on: start - i, achieved: achieved) }
  end

  def progress(category) = described_class.for(user).find { |p| p.category == category }

  it "目標は 1回と、5回ごとに100回まで" do
    expect(described_class::MILESTONES).to eq [ 1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100 ]
  end

  it "4カテゴリを返し、記録がなければ次は1回" do
    expect(described_class.for(user).map(&:category)).to eq %w[exercise meditation reading planning]
    expect(progress("exercise")).to have_attributes(count: 0, latest: nil, next_milestone: 1, percent: 0)
  end

  it "追加した習慣は、4カテゴリの下に名前で並び、できた回数を数える" do
    habit = user.custom_routines.create!(name: "水を飲む", icon: "water")
    6.times { |i| habit.check!(Date.current - i) }
    list = described_class.for(user)
    expect(list.map(&:label)).to eq [ "運動", "瞑想", "読書", "1日の計画", "水を飲む" ]
    expect(list.last).to have_attributes(count: 6, latest: 5, next_milestone: 10)
  end

  it "はじめての1回でバッジ、次は5回" do
    achieve("meditation", 1)
    expect(progress("meditation")).to have_attributes(latest: 1, next_milestone: 5, earned_count: 1)
  end

  it "カテゴリごとに別々に数え、休んだ日は数えない" do
    achieve("exercise", 12)
    achieve("reading", 3)
    achieve("reading", 4, achieved: false)
    expect(progress("exercise")).to have_attributes(count: 12, latest: 10, next_milestone: 15, percent: 40)
    expect(progress("reading").count).to eq 3
    expect(progress("planning").count).to eq 0
  end

  it "100回を超えたら全部もらえた状態" do
    achieve("planning", 101)
    expect(progress("planning")).to have_attributes(latest: 100, next_milestone: nil, percent: 100, earned_count: 21)
  end

  it "他の人の記録は数えない" do
    other = User.create!(email: "cb2@example.com", password: "password1", first_name: "c", last_name: "d")
    other.routines.create!(category: "exercise", current_level: 1).logs.create!(recorded_on: Date.current, achieved: true)
    expect(progress("exercise").count).to eq 0
  end
end

RSpec.describe "プロフィールの習慣ごとのバッジ", type: :request do
  it "4カテゴリを表示する" do
    post guest_login_path
    get profile_path
    expect(response.body).to include("習慣ごとのバッジ", "運動", "瞑想", "読書", "1日の計画")
  end
end
