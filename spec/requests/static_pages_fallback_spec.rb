require "rails_helper"

RSpec.describe "オフラインとエラーの画面" do
  PAGES = {
    "offline.html" => [ "インターネットにつながっていません", "You're offline" ],
    "404.html" => [ "ページが見つかりません", "Page not found" ],
    "400.html" => [ "うまく表示できませんでした", "Something went wrong" ],
    "422.html" => [ "うまく表示できませんでした", "Something went wrong" ],
    "500.html" => [ "うまく表示できませんでした", "Something went wrong" ]
  }.freeze

  PAGES.each do |file, headings|
    it "#{file} は日本語と英語があり、暗い画面にも対応し、ほかのファイルに頼らない" do
      html = Rails.public_path.join(file).read
      expect(html).to include(*headings, "prefers-color-scheme: dark")
      expect(html).not_to match(/<(link|img)\b|\ssrc=/)
    end
  end
end
