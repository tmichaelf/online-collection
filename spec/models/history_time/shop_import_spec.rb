require "rails_helper"

RSpec.describe HistoryTime::ShopImport do
  let(:shop) { HistoryTime::Shop.new(delay: 0) }

  before { stub_history_time_shop }

  def run_import(**options)
    results = []
    described_class.new(shop:, **options).run { |result, subject| results << [ result, subject.try(:name) || subject ] }
    results
  end

  it "creates the four publications and their numbered issues with covers" do
    results = run_import

    expect(HistoryTime::Publication.in_order.pluck(:name)).to eq([ "Ancient History", "Ancient Warfare", "Medieval Warfare", "Medieval World" ])
    expect(results).to contain_exactly(
      [ :added, "Ancient Warfare XVII.6" ], [ :added, "Ancient Warfare 101" ], [ :added, "Ancient History 62" ],
      [ :added, "Ancient History 1" ], [ :added, "Ancient History 0" ], [ :skipped, "Ancient Warfare sample issue (PDF)" ]
    )
    expect(HistoryTime::Publication.find_by!(slug: "ancient-history").issues.oldest_first.pluck(:number)).to eq(%w[0 1 62])

    issue = HistoryTime::Publication.find_by!(slug: "ancient-warfare").issues.find_by!(slug: "xvii-6")
    expect(issue.cover).to be_attached
    expect(issue.cover.filename.to_s).to eq("ancient-warfare-xvii-6.png")
    expect(HistoryTime::Issue.find_by!(name: "Ancient History 1").cover).not_to be_attached
  end

  it "only downloads covers and saves changes that are new when run again" do
    run_import
    WebMock.reset_executed_requests!

    expect(run_import.map(&:first).tally).to eq(unchanged: 5, skipped: 1)
    expect(a_request(:get, %r{cdn\.shopify\.com/s/files/})).not_to have_been_made
  end

  it "updates an issue whose listing changed, matching it by the shop's product id" do
    run_import
    changed = JSON.parse(file_fixture("history_time/products.json").read)
    changed["products"][2]["title"] = "Ancient History Magazine 62"
    stub_history_time_shop(products: changed.to_json)

    expect(run_import).to include([ :updated, "Ancient History 62" ])
    expect(HistoryTime::Issue.find_by!(name: "Ancient History 62")).not_to be_upcoming
  end

  it "can skip the covers" do
    run_import(covers: false)

    expect(HistoryTime::Issue.count).to eq(5)
    expect(ActiveStorage::Attachment.count).to eq(0)
  end

  it "keeps going when a cover can't be downloaded" do
    stub_request(:get, %r{\Ahttps://cdn\.shopify\.com/s/files/}).to_return(status: 503)

    expect(run_import.map(&:first)).to include(:failed)
    expect(HistoryTime::Issue.count).to eq(5)
  end
end
