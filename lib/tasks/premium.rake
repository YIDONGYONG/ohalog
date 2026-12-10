namespace :premium do
  desc '手元で試すために、プレミアムを付ける。例: bin/rails "premium:grant[you@example.com,30]"'
  task :grant, %i[email days] => :environment do |_, args|
    user = User.find_by!(email: args[:email])
    user.update!(premium_until: Integer(args[:days] || 30).days.from_now, premium_plan: "monthly")
    puts "#{user.email}: #{user.premium_until} まで"
  end
end
