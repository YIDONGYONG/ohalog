require "rails_helper"

RSpec.describe "全部できた日のお祝い", type: :request do
  let!(:user) { User.create!(email: "party@example.com", password: "password1", first_name: "a", last_name: "b") }
  let!(:first) { user.custom_routines.create!(name: "水を飲む", icon: "water") }
  let!(:second) { user.custom_routines.create!(name: "本を読む", icon: "pen") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def check(routine, **params)
    post check_custom_routine_path(routine, **params)
    follow_redirect!
  end

  it "ひとつだけでは出ず、最後のひとつで大きく祝う" do
    check(first)
    expect(response.body).not_to include("All Clear!")
    check(second, back_to: "home")
    expect(response.body).to include("All Clear!", 'data-controller="celebration"')
  end

  it "お祝いから、共有のカードへ行ける" do
    check(first)
    check(second, back_to: "home")
    expect(response.body).to include("この喜びをシェアする", 'href="/?show=share#share-card"', 'id="share-card"')
  end

  it "開き直したときや、同じものをもう一度押したときは出ない" do
    check(first)
    check(second)
    get root_path
    expect(response.body).not_to include("All Clear!")
    check(second)
    expect(response.body).not_to include("All Clear!")
  end

  it "基本のルーティンが残っていれば出ない。基本を最後にしても祝う" do
    reading = user.routines.create!(category: :planning, current_level: 1)
    check(first)
    check(second)
    expect(response.body).not_to include("All Clear!")

    post activity_logs_path, headers: { "Accept" => "text/vnd.turbo-stream.html" }, params: { activity_log: { activity_key: reading.category } }
    expect(response.body).to include("All Clear!")
  end
end
