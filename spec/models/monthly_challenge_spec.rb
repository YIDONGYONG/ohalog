require "rails_helper"

RSpec.describe MonthlyChallenge do
  let(:user) { User.create!(email: "mc@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:today) { Date.new(2026, 12, 20) }
  let(:challenge) { described_class.new(user, today: today) }
  let!(:routines) { %i[exercise reading].map { |c| user.routines.create!(category: c, current_level: 1) } }

  # その月の1日から count 日分を達成にする
  def achieve(month_start, count, routine: routines.first, achieved: true)
    count.times { |i| routine.logs.create!(recorded_on: month_start + i, achieved: achieved) }
  end

  it "月に12日達成するともらえる（11日ではまだ）" do
    achieve(Date.new(2026, 12, 1), 11)
    expect(described_class.new(user, today: today).current).to have_attributes(days: 11, earned?: false, percent: 91)
    routines.first.logs.create!(recorded_on: Date.new(2026, 12, 15), achieved: true)
    expect(described_class.new(user, today: today).current).to have_attributes(days: 12, earned?: true, percent: 100)
  end

  it "同じ日に2つ達成しても1回。休んだ日は数えない" do
    achieve(Date.new(2026, 12, 1), 3)
    achieve(Date.new(2026, 12, 1), 3, routine: routines.last)
    achieve(Date.new(2026, 12, 10), 2, achieved: false)
    expect(challenge.current.days).to eq 3
  end

  it "過去の月は、もらえた月だけを新しい順に並べ、今月を先頭にする" do
    achieve(Date.new(2026, 9, 1), 12)
    achieve(Date.new(2026, 10, 1), 5)
    achieve(Date.new(2026, 11, 1), 15)
    expect(challenge.months.map(&:number)).to eq [ 12, 11, 9 ]
  end

  it "記録がなくても、今月は表示する" do
    expect(challenge.months.map { |m| [ m.number, m.days ] }).to eq [ [ 12, 0 ] ]
  end
end

RSpec.describe "プロフィールの月間チャレンジ", type: :request do
  it "今月の進み具合を表示する" do
    post guest_login_path
    get profile_path
    expect(response.body).to include("月間チャレンジ", "回（1日1回まで）")
  end
end
