require "rails_helper"

RSpec.describe "運営者の数字", type: :request do
  def auth(password) = { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("owner", password) }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("STATS_PASSWORD").and_return("test-stats-password")
  end

  it "パスワードを設定していなければ、ページがない" do
    allow(ENV).to receive(:[]).with("STATS_PASSWORD").and_return(nil)
    get stats_path
    expect(response).to have_http_status(:not_found)
  end

  it "パスワードがない・違うと見られない" do
    get stats_path
    expect(response).to have_http_status(:unauthorized)
    get stats_path, headers: auth("wrong")
    expect(response).to have_http_status(:unauthorized)
    expect(response.body).not_to include("가입한 사람")
  end

  it "正しいパスワードで、4つの数字が見られる" do
    get stats_path, headers: auth("test-stats-password")
    expect(response.body).to include("가입한 사람", "다음 날 다시 온 비율", "7일 뒤 다시 온 비율", "유료 회원")
  end

  it "ゲストを除いて、また来た人の割合を数える" do
    today = Date.current
    make = lambda do |name, days_ago, attended: [], **extra|
      user = User.create!(email: "#{name}@example.com", password: "password1", first_name: name, created_at: (today - days_ago).noon, **extra)
      attended.each { |n| user.attendances.create!(attended_on: today - days_ago + n) }
    end
    make.call("a", 10, attended: [ 1, 7 ])
    make.call("b", 10, attended: [ 1 ], premium_until: 1.month.from_now)
    make.call("c", 3)
    make.call("d", 0) # 次の日がまだなので、分母に入れない
    make.call("g", 10, attended: [ 1 ], guest: true)

    metrics = ServiceMetrics.new(today: today)
    expect(metrics.signups).to eq 4
    expect(metrics.premium_members).to eq 1
    expect(metrics.returned_after(1)).to have_attributes(returned: 2, total: 3, percent: 67)
    expect(metrics.returned_after(7)).to have_attributes(returned: 1, total: 2, percent: 50)
  end
end
