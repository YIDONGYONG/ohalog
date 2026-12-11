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

  it "月を押して開いたレポートにも同じ12か月が並び、押した月が選ばれる" do
    travel_to Time.zone.local(2026, 12, 10) do
      post guest_login_path
      get monthly_report_path(month: "2026-11")
      cards = Nokogiri::HTML(response.body).css('nav[aria-label="月の切り替え"] > div > *')
      expect(cards.size).to eq 12
      expect(cards.map { |card| card["aria-current"] }.index("date")).to eq 10
      expect(cards[11]["href"]).to eq monthly_report_path(month: "2026-12")
    end
  end

  it "去年から使っている人は、去年の月も選べる" do
    travel_to Time.zone.local(2026, 2, 10) do
      post guest_login_path
      User.last.update_columns(created_at: Time.zone.local(2025, 11, 1))
      get monthly_report_path(month: "2025-11")
      cards = Nokogiri::HTML(response.body).css('nav[aria-label="月の切り替え"] > div > *')
      expect(cards.size).to eq 24
      expect(cards[10]["aria-current"]).to eq "date"
      expect(cards[9].name).to eq "span"
    end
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
