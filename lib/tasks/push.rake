namespace :push do
  desc "通知に使う鍵と合言葉を作って表示する（保存はしない。Render の環境変数に自分で貼る）"
  task keys: :environment do
    key = WebPush.generate_key
    puts "VAPID_PUBLIC_KEY=#{key.public_key}"
    puts "VAPID_PRIVATE_KEY=#{key.private_key}"
    puts "REMINDER_TOKEN=#{SecureRandom.hex(24)}"
  end
end
