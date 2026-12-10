require "rails_helper"

RSpec.describe "ゲストからの登録", type: :request do
  let(:form) { { user: { first_name: "はな", email: "hana@example.com", password: "password1" } } }

  def guest = User.find(session[:user_id])

  before { post guest_login_path }

  it "同じアカウントのまま登録でき、自分で作った習慣と記録が残る" do
    habit = guest.custom_routines.create!(name: "水を飲む", icon: "glass")
    habit.check!
    id = guest.id

    expect { post users_path, params: form }.not_to change(User, :count)
    user = guest
    expect(user.id).to eq(id)
    expect(user).to have_attributes(guest: false, email: "hana@example.com", first_name: "はな")
    expect(user.authenticate("password1")).to be_truthy
    expect(user.custom_routines.sole.checked_on?).to be true
  end

  it "体験用のサンプルは消える。今日自分で記録した分は残る" do
    mine = guest.visions.create!(title: "英語を話す", content: "毎日少し", target_date: Date.current + 30)
    exercise = guest.routines.find_by!(category: :exercise)
    exercise.logs.create!(recorded_on: Date.current, achieved: true, completed_fully: true)

    post users_path, params: form
    user = guest
    expect(user.visions).to eq([ mine ])
    expect(user.weekly_reviews).to be_empty
    expect(user.routines).to eq([ exercise ])
    expect(user.routine_logs.pluck(:recorded_on)).to eq([ Date.current ])
  end

  it "何も記録していなければ、まっさらな状態から始まる" do
    post users_path, params: form
    expect(guest.routines).to be_empty
    expect(guest.level).to eq(1)
  end

  it "入力に誤りがあれば、ゲストのまま何も消さない" do
    User.create!(email: "hana@example.com", password: "password1", first_name: "a", last_name: "")
    expect { post users_path, params: form }.not_to change { guest.routine_logs.count }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(guest).to be_guest
    expect(response.body).to include('action="/users"')
  end

  it "パスワードが空なら登録しない（誰も知らないパスワードのアカウントを作らない）" do
    form[:user][:password] = ""
    post users_path, params: form
    expect(response).to have_http_status(:unprocessable_entity)
    expect(guest).to be_guest
  end

  it "登録後は、古いゲストの掃除で消えない" do
    post users_path, params: form
    expect { GuestAccount.cleanup!(now: 3.days.from_now) }.not_to change { User.where(email: "hana@example.com").count }
  end

  it "Google で登録しても、記録を引き継ぐ" do
    user = guest
    habit = user.custom_routines.create!(name: "水を飲む", icon: "glass")
    result = GoogleAccount.new("sub" => "g-1", "email" => "g@example.com", "name" => "Hana").find_or_create_user(guest: user)
    expect(result.id).to eq(habit.user_id)
    expect(result.reload).to have_attributes(guest: false, google_uid: "g-1", email: "g@example.com")
  end
end
