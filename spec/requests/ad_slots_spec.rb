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

  it "有効のときは、ホームは一番下だけに出す" do
    with_ad_slots(true) do
      get root_path
      expect(response.body).not_to include("ad-frame-top")
      expect(response.body.scan("ad-frame-bottom").size).to eq(1)
    end
  end

  it "有効のときは、目標・ルーティン・プロフィールの一番上と一番下に出す" do
    with_ad_slots(true) do
      [ visions_path, routines_path, profile_path ].each do |path|
        get path
        body = response.body
        expect(body.scan("ad-frame-top").size).to eq(1), path
        expect(body.scan("ad-frame-bottom").size).to eq(1), path
        expect(body.index("ad-frame-top")).to be < body.index("<main")
        expect(body.index("ad-frame-bottom")).to be > body.index("</main>")
      end
    end
  end

  it "プロフィールの一番下は大きい広告、ほかは小さい広告にする" do
    with_ad_slots(true) do
      get profile_path
      expect(response.body).to include("ad-slot-rectangle")
      get routines_path
      expect(response.body).not_to include("ad-slot-rectangle")
    end
  end

  it "ログインしていない画面（紹介・ログイン）には出さない" do
    delete logout_path
    with_ad_slots(true) do
      get root_path
      expect(response.body).not_to include("ad-slot")
    end
  end

  it "有効のときは、目標が規定の件数に達すると、上下の広告に加えて一覧の途中にも出す" do
    user = User.order(:created_at).last
    with_ad_slots(true) do
      # 一番上と一番下の2枠は常にある。途中の広告は、規定の件数に達してから増える
      get visions_path
      before_count = response.body.scan('class="ad-slot ').size

      (Rails.configuration.x.ad_every_n_visions - user.visions.count).clamp(0, nil).times do |i|
        user.visions.create!(title: "追加の目標#{i}", content: "テスト用", target_date: Date.current + 30)
      end
      get visions_path
      expect(response.body.scan('class="ad-slot ').size).to be > before_count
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
    expect(response.body).to include("プレミアムを見る")

    User.order(:created_at).last.update!(ad_free: true)
    get profile_path
    expect(response.body).to include("広告なしで利用中")
  end
end
