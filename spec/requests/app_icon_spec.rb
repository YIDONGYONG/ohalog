require "rails_helper"

RSpec.describe "アプリのアイコン", type: :request do
  # Rails が最初に作る赤い四角のまま公開しないように、大きさと中身を確かめる
  RAILS_DEFAULT_RED_BYTES = 6_000

  it "マニフェストのアイコンが、指定の大きさで実在する" do
    get pwa_manifest_path
    icons = JSON.parse(response.body).fetch("icons")
    expect(icons.map { |icon| icon["purpose"] }).to include("any", "maskable")
    icons.each do |icon|
      data = Rails.public_path.join(icon["src"].delete_prefix("/")).binread
      expect(data[16, 8].unpack("NN").join("x")).to eq(icon["sizes"].sub("x", "x"))
      expect(data.bytesize).to be > RAILS_DEFAULT_RED_BYTES if icon["sizes"] == "512x512"
    end
  end
end
