require "rails_helper"

RSpec.describe "月間レポート", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  it "未ログインならログイン画面へ移動する" do
    get monthly_report_path
    expect(response).to redirect_to(login_path)
  end

  it "ゲストでも表示できる" do
    post guest_login_path
    get monthly_report_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("迎えた朝")
    expect(response.body).to include("効果を測るものではありません")
  end

  it "不正な月・未来の月を指定しても、エラーにならず表示できる" do
    post guest_login_path
    [ "abc", "2999-01", "1900-01", "" ].each do |value|
      get monthly_report_path(month: value)
      expect(response).to have_http_status(:ok)
    end
  end

  it "前後2か月の月のカードを並べ、押せるのは今月まで" do
    post guest_login_path
    User.last.update_columns(created_at: 3.months.ago)
    month = Date.current.beginning_of_month
    get monthly_report_path(month: (month << 1).strftime("%Y-%m"))
    cards = Nokogiri::HTML(response.body).css('nav[aria-label="月の切り替え"] > *')
    expect(cards.size).to eq 5
    expect(cards.map(&:name)).to eq %w[a a a a span] # 2か月先（未来）は押せない
    expect(cards[2]["aria-current"]).to eq "date"
    expect(cards[1]["href"]).to eq monthly_report_path(month: (month << 2).strftime("%Y-%m"))
  end

  it "プロフィールに今年の12か月が並び、今月までを押すとその月のレポートが開く" do
    travel_to Time.zone.local(2026, 3, 15) do
      post guest_login_path
      get profile_path
      expect(response.body).not_to include("Hello,")
      cards = Nokogiri::HTML(response.body).css('nav[aria-label="月の切り替え"] > div > *')
      expect(cards.size).to eq 12
      expect(cards.map(&:name)).to eq(%w[a a a] + %w[span] * 9)
      expect(cards[2]["aria-current"]).to eq "date"
      get cards[0]["href"]
      expect(response.body).to include("2026年1月")
    end
  end

  it "プロフィールからリンクされている" do
    post guest_login_path
    get profile_path
    expect(response.body).to include(monthly_report_path)
  end
end
