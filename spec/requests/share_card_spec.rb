require "rails_helper"

RSpec.describe "できた！カードの共有", type: :request do
  let!(:user) { User.create!(email: "share@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:habit) { user.custom_routines.create!(name: "水を飲む", icon: "glass") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "今日まだ何もできていなければ、出さない" do
    habit.check!(Date.current - 1)
    get root_path
    expect(response.body).not_to include('data-controller="share-card"')
  end

  it "続けて2日以上なら、連続の日数を出す" do
    habit.check!(Date.current - 1)
    habit.check!
    get root_path
    expect(response.body).to include('data-controller="share-card"', "2日連続でできました")
  end

  it "初めての日は、通算の日数を出す。名前や習慣の内容はカードに入れない" do
    habit.check!
    get root_path
    card = response.body[/<section[^>]*data-controller="share-card".*?<\/section>/m]
    expect(card).to include("これまで1日できました")
    expect(card).not_to include("水を飲む")
  end
end
