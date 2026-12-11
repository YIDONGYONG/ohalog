require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module App
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 7.2

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    config.i18n.default_locale = :ja
    config.i18n.available_locales = %i[ja en]

    # 広告枠の表示。広告タグを入れる準備ができるまでは false（枠そのものを出さない）。
    # 開発環境では、レイアウト確認のために仮の枠を表示する（config/environments/development.rb）
    # プライバシーポリシーに載せる連絡先（未設定なら表示しない）
    # 利用者に公開する問い合わせ先。環境変数 CONTACT_EMAIL があれば、そちらを使う
    config.x.contact_email = ENV["CONTACT_EMAIL"].presence || "dlehddyd535@gmail.com"
    # 特定商取引法の表記に載せる、販売者の名前・住所・電話番号。リポジトリは公開なので、コードには書かず環境変数で入れる。
    # 有料の販売を始める前に、必ず設定すること
    config.x.seller = { name: ENV["SELLER_NAME"], address: ENV["SELLER_ADDRESS"], phone: ENV["SELLER_PHONE"] }
    # メールの送信（問い合わせ・パスワードの再設定）。SMTP_USERNAME と SMTP_PASSWORD を設定したときだけ送る。
    # 設定がないときは「送った」と言わず、問い合わせ先のメールアドレスを案内する
    config.x.mail_enabled = ENV["SMTP_USERNAME"].present? && ENV["SMTP_PASSWORD"].present?
    if config.x.mail_enabled
      config.action_mailer.delivery_method = :smtp
      config.action_mailer.raise_delivery_errors = true
      config.action_mailer.smtp_settings = {
        address: ENV["SMTP_ADDRESS"].presence || "smtp.gmail.com",
        port: 587,
        user_name: ENV["SMTP_USERNAME"],
        password: ENV["SMTP_PASSWORD"],
        authentication: :plain,
        enable_starttls_auto: true,
        open_timeout: 5,
        read_timeout: 10
      }
    end
    config.x.ad_slots = false
    # 目標一覧で、何件ごとに広告枠を1つ挟むか
    config.x.ad_every_n_visions = 3
    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "Tokyo"
    # Turbo はページ移動を fetch で行う。Rails が付ける Link: rel=preload ヘッダーを、そのたびにブラウザが処理して
    # 「preloaded but not used」の警告が出るため無効にする（CSS は <head> の link で読み込まれる）
    config.action_view.preload_links_header = false
    # config.eager_load_paths << Rails.root.join("extras")
    # config/application.rb
  end
end
