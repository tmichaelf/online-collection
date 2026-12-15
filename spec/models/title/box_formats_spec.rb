require "rails_helper"

RSpec.describe Title::BoxFormats do
  it "makes every title a big box unless told otherwise" do
    expect(Title.new.box_format).to eq("big_box")
    expect(build(:title, :small_box)).to be_small_box
  end

  it "accepts only known box formats" do
    title = build(:title, box_format: "jewel_case")
    expect(title).not_to be_valid
    expect(title.errors[:box_format]).to be_present
  end

  it "labels each format" do
    expect(build(:title).box_format_label).to eq("Big box")
    expect(Title.box_format_options).to eq([ [ "Big box", "big_box" ], [ "Small box", "small_box" ] ])
  end

  it "searches within one box format, or every format when none is given" do
    big = create(:title, name: "Ultima VII")
    small = create(:title, :small_box, name: "Ultima IX")

    expect(Title.search(query: "ultima", box_format: "small_box")).to eq([ small ])
    expect(Title.search(query: "ultima", box_format: "big_box")).to eq([ big ])
    expect(Title.search(query: "ultima")).to contain_exactly(big, small)
  end

  it "counts the titles of each box format, zero included" do
    create(:title)
    expect(Title.box_format_counts).to eq("big_box" => 1, "small_box" => 0)
  end
end
