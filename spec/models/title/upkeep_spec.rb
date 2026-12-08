require "rails_helper"

RSpec.describe Title::Upkeep do
  def photo(name = "front.png")
    Rack::Test::UploadedFile.new(file_fixture(name), "image/png")
  end

  def all_faces
    Title::FACES.to_h { |face| [ Title.face_attribute(face), photo ] }
  end

  describe ".needing" do
    it "finds titles missing any box photo" do
      complete = create(:title, **all_faces)
      partial = create(:title, front_image: photo)
      bare = create(:title)

      expect(Title.needing("photos")).to contain_exactly(partial, bare)
      expect(Title.needing("front")).to contain_exactly(bare)
      expect(Title.needing("back")).to contain_exactly(partial, bare)
      expect(Title.needing("photos")).not_to include(complete)
    end

    it "doesn't count the inside of a cover as a box photo" do
      title = create(:title, inner_left_image: photo)
      expect(Title.needing("photos")).to include(title)
    end

    it "finds flip-up covers with only one of their two photos" do
      half = create(:title, inner_bottom_image: photo)
      create(:title, inner_top_image: photo, inner_bottom_image: photo)
      create(:title, inner_left_image: photo)

      expect(Title.needing("flip_up_cover")).to contain_exactly(half)
      expect(Title.need_label("flip_up_cover")).to eq("Flip-up cover missing a photo")
    end

    it "finds titles with a blank or missing detail" do
      blank = create(:title, publisher: "")
      missing = create(:title, publisher: nil, release_year: nil)
      create(:title)

      expect(Title.needing("publisher")).to contain_exactly(blank, missing)
      expect(Title.needing("release_year")).to contain_exactly(missing)
    end

    it "finds titles that aren't fully measured or have no reference links" do
      measured = create(:title, box_width_mm: 230, box_height_mm: 290, box_depth_mm: 60, wikidata_id: "Q1")
      half_measured = create(:title, box_width_mm: 230)

      expect(Title.needing("measurements")).to contain_exactly(half_measured)
      expect(Title.needing("references")).to contain_exactly(half_measured)
      expect(Title.needing("measurements")).not_to include(measured)
    end

    it "finds titles with admin notes" do
      noted = create(:title, admin_notes: "<div>Rescan the bottom</div>")
      create(:title)

      expect(Title.needing("notes")).to contain_exactly(noted)
    end

    it "finds titles not yet linked to PriceCharting" do
      unlinked = create(:title)
      create(:title, pricecharting_id: "pc-games/doom")
      expect(Title.needing("pricecharting")).to contain_exactly(unlinked)
    end

    it "returns every title for an unknown need" do
      title = create(:title)
      expect(Title.needing("nonsense")).to contain_exactly(title)
    end
  end

  describe ".need_counts" do
    it "counts the titles with each need" do
      create(:title, genre: nil)
      create(:title)

      counts = Title.need_counts
      expect(counts.keys).to eq(Title::NEEDS)
      expect(counts).to include("photos" => 2, "genre" => 1, "publisher" => 0)
    end
  end
end
