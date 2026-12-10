require "rails_helper"

RSpec.describe "今日の気分", type: :request do
  let!(:user) { User.create!(email: "mood@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "ホームに5つの顔を表示する" do
    get root_path
    expect(response.body).to include("How do you feel today?")
    expect(response.body.scan('name="feeling"').size).to eq 5
  end

  it "選ぶとカードが消え、次にホームを開いても出ない" do
    post mood_check_path, params: { feeling: "good" }, as: :turbo_stream
    expect(response.body).to include('action="remove"', 'target="mood_check"')
    get root_path
    expect(response.body).not_to include("How do you feel today?")
  end

  it "次の日は、また表示する" do
    MoodCheck.record(user, "good", date: Date.current - 1)
    get root_path
    expect(response.body).to include("How do you feel today?")
  end

  it "同じ日にもう一度送られたら、上書きする" do
    post mood_check_path, params: { feeling: "good" }, as: :turbo_stream
    post mood_check_path, params: { feeling: "bad" }
    expect(response).to redirect_to(root_path)
    expect(user.mood_checks.pluck(:checked_on, :feeling)).to eq [ [ Date.current, "bad" ] ]
  end

  it "知らない値は保存しない" do
    post mood_check_path, params: { feeling: "xxx" }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(MoodCheck.count).to eq 0
  end

  it "気分の記録がある古いゲストも、掃除できる" do
    guest = GuestAccount.create!(now: 2.days.ago)
    guest.update_columns(created_at: 2.days.ago)
    MoodCheck.record(guest, "okay")
    expect { GuestAccount.cleanup! }.to change(User, :count).by(-1)
  end
end
