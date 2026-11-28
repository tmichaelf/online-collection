require "rails_helper"
require "rake"

RSpec.describe "titles rake tasks" do
  before(:all) do
    Rails.application.load_tasks if Rake::Task.tasks.none? { |task| task.name == "titles:refresh_metadata" }
  end

  it "fills in blank details and reports titles that need a pick" do
    create(:title, name: "Doom", igdb_url: "https://www.igdb.com/games/doom")
    create(:title, name: "Mystery Box")
    allow(GameMetadata::Igdb).to receive(:available?).and_return(true)
    allow(GameMetadata::Igdb).to receive(:find_by_url)
      .and_return(GameMetadata::Game.new(id: "igdb-673", source: "IGDB", name: "Doom", themes: [ "Action" ]))
    allow(GameMetadata).to receive(:search).and_return([])

    Rake::Task["titles:refresh_metadata"].reenable
    expect { Rake::Task["titles:refresh_metadata"].invoke }.to output(
      /Updated   Doom: themes\nSkipped   Mystery Box: .*\n1 updated, 0 already complete, 1 skipped, 0 failed/
    ).to_stdout
  end
end
