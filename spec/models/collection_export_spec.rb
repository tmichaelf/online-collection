require "rails_helper"

RSpec.describe CollectionExport do
  let(:collector) { create(:user, username: "michael") }

  def parse(export)
    expect(export.to_csv).to start_with("﻿")
    CSV.parse(export.to_csv.delete_prefix("﻿"), headers: true)
  end

  describe CollectionExport::Titles do
    it "lists the collector's copies in title order with their details, notes and market value" do
      ultima = create(:title, name: "Ultima VII", publisher: "Origin Systems", release_year: 1992, platform: "MS-DOS")
      forge = create(:title, name: "Ultima VII: Forge of Virtue", base_title: ultima)
      create(:title_price, title: ultima, source: "manual", condition: "complete", amount_cents: 6000)
      create(:title_price, title: ultima, source: "pricecharting", condition: "complete", amount_cents: 4550)
      create(:title_price, title: forge, source: "manual", condition: "loose", amount_cents: 1200)
      create(:collection_item, user: collector, title: forge, condition: "incomplete", acquired_on: Date.new(2024, 5, 1))
      create(:collection_item, user: collector, title: ultima, condition: "complete", notes: "<div>My <strong>first</strong> big box.</div>")
      create(:collection_item, title: create(:title, name: "Someone Else's Game"))

      rows = parse(described_class.new(collector))

      expect(rows.map { |row| row["Title"] }).to eq([ "Ultima VII", "Ultima VII: Forge of Virtue" ])
      expect(rows[0].to_h).to include(
        "Record" => format("%04d", ultima.id), "Publisher" => "Origin Systems", "Release year" => "1992",
        "Platform" => "MS-DOS", "Condition" => "Complete in box", "Notes" => "My first big box.",
        "Market value low (USD)" => "45.50", "Market value high (USD)" => "60.00", "Expansion for" => nil
      )
      expect(rows[1].to_h).to include(
        "Expansion for" => "Ultima VII", "Condition" => "Incomplete", "Acquired on" => "2024-05-01",
        "Market value low (USD)" => "12.00", "Notes" => nil
      )
    end

    it "keeps text a spreadsheet would run as a formula as plain text" do
      create(:collection_item, user: collector, notes: "<div>=HYPERLINK(\"http://evil.example\")</div>")

      expect(parse(described_class.new(collector)).first["Notes"]).to eq("'=HYPERLINK(\"http://evil.example\")")
    end

    it "has only a heading row for an empty collection" do
      expect(described_class.new(collector).to_csv.lines.size).to eq(1)
    end

    it "names the file after the collector, the kind and the day" do
      expect(described_class.new(collector).filename).to eq("michael-titles-#{Date.current.iso8601}.csv")
    end
  end

  describe CollectionExport::Computers do
    it "lists the collector's computers with their spec sheet" do
      create(:computer, :with_hardware, user: collector, name: "Packard Bell Legend 300", form_factor: "all_in_one", notes: "<div>Found at a yard sale.</div>")
      create(:computer, name: "Someone Else's PC")

      rows = parse(described_class.new(collector))

      expect(rows.size).to eq(1)
      expect(rows.first.to_h).to include(
        "Name" => "Packard Bell Legend 300", "Form factor" => "All-in-one", "Status" => "Working",
        "Processor" => "Intel 486DX2 66 MHz", "Drives" => "3.5\" 1.44 MB floppy\nMitsumi 2× CD-ROM",
        "Notes" => "Found at a yard sale."
      )
    end
  end

  describe CollectionExport::Magazines do
    it "lists the issues the collector owns, by publication and issue" do
      publication = create(:history_time_publication, name: "Ancient Warfare")
      later = create(:history_time_issue, publication: publication, volume: 17, issue_number: 6, theme: "Rome at war")
      earlier = create(:history_time_issue, publication: publication, volume: 17, issue_number: 2)
      create(:history_time_copy, user: collector, issue: later)
      create(:history_time_copy, user: collector, issue: earlier)
      create(:history_time_copy, issue: create(:history_time_issue))

      rows = parse(described_class.new(collector))

      expect(rows.map { |row| row["Issue"] }).to eq([ earlier.number, later.number ])
      expect(rows[1].to_h).to include("Publication" => "Ancient Warfare", "Theme" => "Rome at war")
    end
  end

  describe CollectionExport::Wantlist do
    it "lists the collector's wants with what a complete copy sells for" do
      darklands = create(:title, name: "Darklands")
      create(:title_price, title: darklands, condition: "complete", amount_cents: 8000)
      create(:want, user: collector, title: darklands)
      create(:want, title: create(:title, name: "Someone Else's Want"))

      rows = parse(described_class.new(collector))

      expect(rows.map { |row| row["Title"] }).to eq([ "Darklands" ])
      expect(rows.first["Complete in box low (USD)"]).to eq("80.00")
    end
  end

  it "only builds the kinds it knows" do
    expect(described_class.for(collector, "titles")).to be_a(CollectionExport::Titles)
    expect { described_class.for(collector, "users") }.to raise_error(KeyError)
  end
end
