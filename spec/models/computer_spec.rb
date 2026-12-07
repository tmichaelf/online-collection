require "rails_helper"

RSpec.describe Computer, type: :model do
  it "needs a name, squished" do
    expect(build(:computer, name: " ")).not_to be_valid
    expect(create(:computer, name: "  Compaq   Presario ").name).to eq("Compaq Presario")
  end

  it "only takes known form factors and statuses" do
    expect(build(:computer, form_factor: "mainframe")).not_to be_valid
    expect(build(:computer, status: "haunted")).not_to be_valid
  end

  it "keeps the year in a sensible range" do
    expect(build(:computer, release_year: 1969)).not_to be_valid
    expect(build(:computer, release_year: nil)).to be_valid
  end

  it "describes itself as maker, year and form factor" do
    expect(build(:computer, manufacturer: "Apple", release_year: 1984, form_factor: "all_in_one").byline).to eq("Apple · 1984 · All-in-one")
    expect(build(:computer, manufacturer: "", release_year: nil, form_factor: "tower").byline).to eq("Tower")
  end

  it "lists the filled-in hardware in spec sheet order, splitting multi-line parts" do
    computer = build(:computer, operating_system: "MS-DOS 6.22", cpu: "486DX2", sound: " ", drives: "Floppy\n\nCD-ROM\n")

    expect(computer.hardware).to eq("Processor" => "486DX2", "Drives" => [ "Floppy", "CD-ROM" ], "Operating system" => "MS-DOS 6.22")
  end

  describe "photo" do
    it "takes a picture" do
      computer = create(:computer, photo: fixture_file_upload("front.png", "image/png"))
      expect(computer.photo).to be_attached
    end

    it "refuses anything that isn't a picture" do
      computer = build(:computer, photo: fixture_file_upload("notes.txt", "text/plain"))
      expect(computer).not_to be_valid
      expect(computer.errors[:photo]).to include("must be a JPEG, PNG, GIF or WebP picture")
    end

    it "can be removed" do
      computer = create(:computer, photo: fixture_file_upload("front.png", "image/png"))
      computer.update!(remove_photo: true)
      expect(computer.reload.photo).not_to be_attached
    end

    it "is replaced rather than removed when a new one comes with the remove box ticked" do
      computer = create(:computer, photo: fixture_file_upload("front.png", "image/png"))
      computer.update!(remove_photo: true, photo: fixture_file_upload("side.png", "image/png"))
      expect(computer.reload.photo.filename.to_s).to eq("side.png")
    end
  end

  it "goes with its collector's account" do
    computer = create(:computer)
    expect { computer.user.destroy }.to change(Computer, :count).by(-1)
  end
end
