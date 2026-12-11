require "rails_helper"

RSpec.describe "パスワードの再設定", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let!(:user) { User.create!(email: "forgot@example.com", password: "password1", first_name: "a") }

  before { ActionMailer::Base.deliveries.clear }

  def request_reset(email)
    perform_enqueued_jobs { post password_resets_path, params: { email: email } }
  end

  def token_from_mail = ActionMailer::Base.deliveries.last.body.decoded[%r{password_resets/([^/\s]+)/edit}, 1]

  it "ログイン画面から開ける" do
    get login_path
    expect(response.body).to include(%(href="#{new_password_reset_path}"), "パスワードを忘れた方")
  end

  it "登録したアドレスに届いたリンクで、パスワードを変えてログインできる" do
    request_reset(user.email)
    expect(ActionMailer::Base.deliveries.sole.to).to eq [ user.email ]
    token = token_from_mail

    get edit_password_reset_path(token)
    expect(response.body).to include("新しいパスワード")
    patch password_reset_path(token), params: { password: "newpassword1" }
    expect(response).to redirect_to(login_path)
    expect(user.reload.authenticate("newpassword1")).to be_truthy

    # 一度使ったリンクは、もう使えない
    get edit_password_reset_path(token)
    expect(response).to redirect_to(new_password_reset_path)
  end

  it "登録がないアドレスでも、同じ表示にする（メールは送らない）" do
    request_reset("nobody@example.com")
    expect(response).to redirect_to(login_path)
    expect(ActionMailer::Base.deliveries).to be_empty
    follow_redirect!
    expect(response.body).to include("登録がある場合は、メールを送りました。")
  end

  it "15分を過ぎたリンクは使えない" do
    request_reset(user.email)
    token = token_from_mail
    travel 16.minutes do
      patch password_reset_path(token), params: { password: "newpassword1" }
      expect(response).to redirect_to(new_password_reset_path)
    end
    expect(user.reload.authenticate("password1")).to be_truthy
  end

  it "空や短いパスワードには変えられない" do
    request_reset(user.email)
    token = token_from_mail
    [ "", "short" ].each do |password|
      patch password_reset_path(token), params: { password: password }
      expect(response).to have_http_status(:unprocessable_entity)
    end
    expect(user.reload.authenticate("password1")).to be_truthy
  end

  it "でたらめなリンクは使えない" do
    get edit_password_reset_path("bogus")
    expect(response).to redirect_to(new_password_reset_path)
  end

  it "メールの設定がないときは、送ったと言わない" do
    allow(Rails.configuration.x).to receive(:mail_enabled).and_return(false)
    request_reset(user.email)
    expect(response).to redirect_to(new_password_reset_path)
    follow_redirect!
    expect(response.body).to include("送れませんでした")
  end
end
