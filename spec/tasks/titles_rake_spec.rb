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

  it "links titles to their Steam pages and reports the rest" do
    create(:title, name: "Caesar III")
    create(:title, name: "Mystery Box")
    create(:title, name: "Doom", steam_app_id: 2280)
    allow(GameMetadata::Steam).to receive(:search).with("Caesar III")
      .and_return([ GameMetadata::Steam::App.new(app_id: 517790, name: "Caesar™ 3", publishers: [ "Activision" ], developers: []) ])
    allow(GameMetadata::Steam).to receive(:search).with("Mystery Box").and_return([])

    Rake::Task["titles:link_steam"].reenable
    expect { Rake::Task["titles:link_steam"].invoke }.to output(
      %r{Linked    Caesar III: Caesar™ 3 \(https://store.steampowered.com/app/517790/\)\nSkipped   Mystery Box: .*\n1 linked, 1 skipped, 0 failed}
    ).to_stdout
    expect(Title.find_by(name: "Caesar III").steam_app_id).to eq(517790)
  end
end
