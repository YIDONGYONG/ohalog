require "rails_helper"

RSpec.describe "アプリの名前", type: :request do
  it "日本語の画面とホーム画面の名前は、コツログ" do
    get root_path
    expect(response.body).to include("コツログ")
    expect(response.body).not_to include("おはログ")
    get pwa_manifest_path
    expect(JSON.parse(response.body)).to include("name" => "コツログ", "short_name" => "コツログ")
  end

  it "英語の画面は KotsuLog" do
    english = { "Accept-Language" => "en-US,en" }
    get root_path, headers: english
    expect(response.body).to include("KotsuLog")
    expect(response.body).not_to include("Ohalog")
    get pwa_manifest_path, headers: english
    expect(JSON.parse(response.body)).to include("name" => "KotsuLog")
  end

  it "オフラインの案内やエラー画面にも、古い名前が残っていない" do
    files = Dir[Rails.public_path.join("*.html")] + [ Rails.public_path.join("service-worker.js").to_s ]
    files.each { |file| expect(File.read(file)).not_to match(/おはログ|Ohalog/), file }
  end
end
