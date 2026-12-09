require "rails_helper"

RSpec.describe "AIコーチ・ホーム画面のショートカット", type: :request do
  let!(:user) { User.create!(email: "co@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "ひとことを表示する（鍵がなくても定型文で動く）" do
    get coach_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("今日のひとこと")
    expect(user.coach_messages.count).to eq 1
  end

  it "始めている人のホームに、後から読み込む枠を出す" do
    post routines_path
    get root_path
    expect(response.body).to include('id="coach"').and include(coach_path)
  end

  it "ログインしていない人は見られない" do
    delete logout_path
    get coach_path
    expect(response).to redirect_to(login_path)
  end

  it "マニフェストに、ホーム画面の長押しショートカットがある" do
    get pwa_manifest_path
    shortcuts = JSON.parse(response.body)["shortcuts"]
    expect(shortcuts.map { |s| s["url"] }).to eq %w[/routines /visions /profile]
  end
end
