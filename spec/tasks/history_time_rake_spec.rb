require "rails_helper"
require "rake"

RSpec.describe "history_time rake tasks" do
  before(:all) do
    Rails.application.load_tasks if Rake::Task.tasks.none? { |task| task.name == "history_time:import" }
  end

  it "imports the issues and reports what it did" do
    stub_history_time_shop
    stub_const("ENV", ENV.to_h.merge("HISTORY_TIME_DELAY" => "0"))

    Rake::Task["history_time:import"].reenable
    expect { Rake::Task["history_time:import"].invoke }.to output(
      /Added     Ancient Warfare XVII\.6\n.*Skipped   Ancient Warfare sample issue \(PDF\): not a numbered issue\n.*5 added, 0 updated, 0 unchanged, 1 skipped, 0 failed\./m
    ).to_stdout
  end
end
