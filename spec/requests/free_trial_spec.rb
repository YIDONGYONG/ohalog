require "rails_helper"

RSpec.describe "7日間の無料体験の案内", type: :request do
  let!(:user) { User.create!(email: "trial@example.com", password: "password1", first_name: "a") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "はじめての人には、無料のあと有料になることと一緒に出す" do
    get premium_path
    expect(response.body).to include("7日間無料で試す", "その後は自動で有料になります")
  end

  it "前にプレミアムを使った人には出さない" do
    user.update!(premium_until: 1.day.ago)
    get premium_path
    expect(response.body).not_to include("7日間無料")
  end
end
