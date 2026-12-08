require "rails_helper"

RSpec.describe Title::Companies do
  it "splits a list of companies, keeping commas that belong to a name" do
    expect(Title.company_names("Sierra On-Line, Activision; Interplay Productions, Inc.")).to eq([ "Sierra On-Line", "Activision", "Interplay Productions, Inc." ])
    expect(Title.company_names(nil)).to eq([])
    expect(build(:title, publisher: "LucasArts", developer: "LucasArts, Aspyr").developers).to eq([ "LucasArts", "Aspyr" ])
  end

  it "finds titles crediting a company alone or among others" do
    alone = create(:title, name: "King's Quest", publisher: "Sierra On-Line")
    first = create(:title, name: "Gabriel Knight", publisher: "Sierra On-Line, Activision")
    last = create(:title, name: "Quest for Glory", publisher: "Activision, Sierra On-Line")
    middle = create(:title, name: "Phantasmagoria", publisher: "Activision, Sierra On-Line, Vivendi")
    create(:title, name: "Doom", publisher: "id Software")
    create(:title, name: "Lookalike", publisher: "Sierra On-Line Europe")

    expect(Title.crediting(:publisher, "Sierra On-Line")).to contain_exactly(alone, first, last, middle)
    expect(Title.search(publisher: "Activision")).to contain_exactly(first, last, middle)
    expect(Title.filter_options[:publishers]).to eq([ "Activision", "id Software", "Sierra On-Line", "Sierra On-Line Europe", "Vivendi" ])
  end

  it "relates titles that share any one company" do
    title = create(:title, name: "Gabriel Knight", developer: "Sierra On-Line, Jane Jensen")
    other = create(:title, name: "Gabriel Knight 2", developer: "Jane Jensen")

    expect(title.related_titles).to eq([ [ other, "Same developer" ] ])
  end
end
