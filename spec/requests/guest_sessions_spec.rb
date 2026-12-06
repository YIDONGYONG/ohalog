require "rails_helper"

RSpec.describe "GuestSessions", type: :request do
  it "logs in as a new guest and shows the home screen with sample data" do
    expect { post guest_login_path }.to change { User.where(guest: true).count }.by(1)
    expect(response).to redirect_to(root_path)

    follow_redirect!
    expect(response.body).to include("ゲスト ユーザー", "レベルアップ")
    get routines_path
    expect(response).to have_http_status(:ok)
  end

  it "gives each visitor a separate guest" do
    post guest_login_path
    first_id = session[:user_id]
    delete logout_path
    post guest_login_path
    expect(session[:user_id]).not_to eq(first_id)
  end

  it "does not create a guest when already logged in" do
    post guest_login_path
    expect { post guest_login_path }.not_to change(User, :count)
  end

  it "resets the session (session fixation)" do
    expect_any_instance_of(GuestSessionsController).to receive(:reset_session).and_call_original
    post guest_login_path
  end

  it "ignores a guest flag sent from the registration form" do
    post users_path, params: { user: { email: "x@example.com", password: "password1", password_confirmation: "password1",
                                       first_name: "a", last_name: "b", guest: "1" } }
    expect(User.find_by(email: "x@example.com")).not_to be_guest
  end

  it "offers the button on the landing and login pages" do
    [ root_path, login_path ].each do |path|
      get path
      expect(response.body).to include("ゲストとして試す", 'data-turbo-submits-with="準備中')
    end
  end
end
