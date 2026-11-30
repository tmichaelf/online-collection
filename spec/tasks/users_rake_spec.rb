require "rails_helper"
require "rake"

RSpec.describe "users rake tasks" do
  before(:all) do
    Rails.application.load_tasks if Rake::Task.tasks.none? { |task| task.name == "users:grant_superadmin" }
  end

  def run(task, *args)
    Rake::Task[task].reenable
    Rake::Task[task].invoke(*args)
  end

  it "grants superadmin access by username or email address" do
    user = create(:user, username: "michael", email_address: "michael@example.com")
    expect { run("users:grant_superadmin", "michael") }.to output(/michael \(michael@example.com\) is now a superadmin/).to_stdout
    expect(user.reload).to be_superadmin

    expect { run("users:revoke_superadmin", "Michael@Example.com") }.to output(/is no longer a superadmin/).to_stdout
    expect(user.reload).not_to be_superadmin
  end

  it "stops when there is no such account" do
    expect { run("users:grant_superadmin", "nobody") }.to raise_error(SystemExit).and output(/No account/).to_stderr
  end
end
