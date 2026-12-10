require "rails_helper"

RSpec.describe "出席", type: :request do
  let!(:user) { User.create!(email: "att@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "ホームを開くと、今日の出席になる" do
    get root_path
    expect(response.body).to include("今日は出席しました（これまで1日）")
    expect(user.attendances.pluck(:attended_on)).to eq [ Date.current ]
  end

  it "同じ日に何度開いても1日。次の日に開くと2日になる" do
    2.times { get root_path }
    expect(user.attendances.count).to eq 1

    travel 1.day do
      post login_path, params: { email: user.email, password: "password1" }
      get root_path
      expect(response.body).to include("今日は出席しました（これまで2日）")
    end
  end

  it "押すと1日分を記録し、同じ日は2回数えない" do
    post attendance_path, as: :turbo_stream
    expect(response.body).to include('target="attendance"', "今日は出席しました（これまで1日）")
    post attendance_path
    expect(user.attendances.count).to eq 1
  end

  it "あいた日があっても、通算の回数は減らない" do
    Attendance.check_in!(user, date: Date.current - 10)
    Attendance.check_in!(user, date: Date.current - 9)
    get root_path
    expect(response.body).to include("今日は出席しました（これまで3日）")
  end

  it "出席の記録がある古いゲストも、掃除できる" do
    guest = GuestAccount.create!(now: 2.days.ago)
    guest.update_columns(created_at: 2.days.ago)
    Attendance.check_in!(guest)
    expect { GuestAccount.cleanup! }.to change(User, :count).by(-1)
  end
end
