namespace :users do
  desc "Make an account a superadmin, who runs the site: bin/rails \"users:grant_superadmin[username or email]\""
  task :grant_superadmin, [ :login ] => :environment do |_task, args|
    user = find_user!(args[:login])
    user.update!(superadmin: true)
    puts "#{user.username} (#{user.email_address}) is now a superadmin."
  end

  desc "Take superadmin access away from an account: bin/rails \"users:revoke_superadmin[username or email]\""
  task :revoke_superadmin, [ :login ] => :environment do |_task, args|
    user = find_user!(args[:login])
    user.update!(superadmin: false)
    puts "#{user.username} (#{user.email_address}) is no longer a superadmin."
  end

  def find_user!(login)
    abort "Give a username or email address, for example: bin/rails \"users:grant_superadmin[michael]\"" if login.blank?

    User.find_by(username: login.strip.downcase) || User.find_by(email_address: login.strip.downcase) ||
      abort("No account with the username or email address #{login.inspect}.")
  end
end
