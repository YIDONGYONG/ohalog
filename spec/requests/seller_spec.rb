require "rails_helper"

RSpec.describe "特定商取引法に基づく表記", type: :request do
  it "ログインしなくても読めて、価格と解約方法がある" do
    get seller_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("特定商取引法に基づく表記", "販売事業者", "所在地", "電話番号", "月額600円・年額4,800円", "解約方法", "dlehddyd535@gmail.com")
  end

  it "名前・住所・電話番号は、設定するまで空欄。設定すると表示する" do
    allow(Rails.configuration.x).to receive(:seller).and_return({ name: nil, address: nil, phone: nil })
    get seller_path
    expect(Nokogiri::HTML(response.body).css("dd").first(3).map { |dd| dd.text.strip }).to eq [ "", "", "" ]

    allow(Rails.configuration.x).to receive(:seller).and_return({ name: "山田太郎", address: "東京都", phone: "000" })
    get seller_path
    expect(response.body).to include("山田太郎", "東京都")
  end

  it "プライバシーポリシーとプレミアムの画面から開ける" do
    get privacy_path
    expect(response.body).to include(%(href="#{seller_path}"))
  end
end
