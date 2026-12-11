require "rails_helper"

RSpec.describe "画面の言語", type: :request do
  ENGLISH_HEADERS = { "Accept-Language" => "en-US,en" }.freeze

  it "日本語の画面は、あいさつ・気分の質問・ゲストの呼び方が日本語" do
    post guest_login_path
    get root_path
    expect(response.body).to include("こんにちは", "ゲストさん", "今日の気分は？")
    expect(response.body).not_to include("Hello,", "How do you feel today?", "User Guest")
  end

  it "英語の画面は英語" do
    post guest_login_path, headers: ENGLISH_HEADERS
    get root_path, headers: ENGLISH_HEADERS
    expect(response.body).to include("Hello,", "Guest", "How do you feel today?")
    expect(response.body).not_to include("こんにちは", "ゲストさん")
  end
end
