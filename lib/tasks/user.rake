namespace :user do
  desc "TODO"
  task create_challenge: :environment do
    User.find_each do |user|
      user.create_random_challenge!
    end
  end
end
