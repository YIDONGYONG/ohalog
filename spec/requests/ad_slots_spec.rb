require "rails_helper"

RSpec.describe "広告枠", type: :request do
  before { post guest_login_path }

  def with_ad_slots(value)
    original = Rails.configuration.x.ad_slots
    Rails.configuration.x.ad_slots = value
    yield
  ensure
    Rails.configuration.x.ad_slots = original
  end

  it "無効のときは、どの画面にも広告枠を出さない" do
    with_ad_slots(false) do
      [ root_path, visions_path, profile_path, routines_path ].each do |path|
        get path
        expect(response.body).not_to include("ad-slot")
      end
    end
  end

  it "有効のときは、ホームとプロフィールに出す" do
    with_ad_slots(true) do
      [ root_path, profile_path ].each do |path|
        get path
        expect(response.body).to include("ad-slot")
      end
    end
  end

  it "有効のときは、目標が規定の件数に達すると一覧の途中に出す（足りない間は出さない）" do
    user = User.order(:created_at).last
    with_ad_slots(true) do
      get visions_path
      expect(response.body).not_to include("ad-slot") if user.visions.count < Rails.configuration.x.ad_every_n_visions

      (Rails.configuration.x.ad_every_n_visions - user.visions.count).times do |i|
        user.visions.create!(title: "追加の目標#{i}", content: "テスト用", target_date: Date.current + 30)
      end
      get visions_path
      expect(response.body).to include("ad-slot")
    end
  end

  it "有効でも、ルーティン画面（タイマーとボタンの画面）には出さない" do
    with_ad_slots(true) do
      get routines_path
      expect(response.body).not_to include("ad-slot")
    end
  end
end

RSpec.describe "広告なし（ad_free）", type: :request do
  before do
    post guest_login_path
    Rails.configuration.x.ad_slots = true
  end

  after { Rails.configuration.x.ad_slots = false }

  it "広告なしのユーザーには、有効でも広告枠を出さない" do
    User.order(:created_at).last.update!(ad_free: true)
    [ root_path, profile_path ].each do |path|
      get path
      expect(response.body).not_to include("ad-slot")
    end
  end

  it "プロフィールに、未購入なら案内・購入済みなら利用中の表示を出す" do
    get profile_path
    expect(response.body).to include("広告を消す")

    User.order(:created_at).last.update!(ad_free: true)
    get profile_path
    expect(response.body).to include("広告なしで利用中")
  end
end
