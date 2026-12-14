require "rails_helper"

RSpec.describe Title::BoxFaces, type: :model do
  def image_upload(name, content_type: "image/png")
    Rack::Test::UploadedFile.new(file_fixture(name), content_type)
  end

  it "has an attachment for each of the six sides" do
    expect(Title::FACES).to eq(%w[ front back top bottom left right ])
    Title::FACES.each do |face|
      expect(Title.new.face_image(face)).to be_a(ActiveStorage::Attached::One)
    end
  end

  it "labels the side faces" do
    expect(Title.face_label("left")).to eq("Left side")
    expect(Title.face_label("front")).to eq("Front")
  end

  it "tracks which faces are attached and missing" do
    title = create(:title, front_image: image_upload("front.png"), left_image: image_upload("side.png"))
    expect(title.attached_faces).to eq(%w[ front left ])
    expect(title.missing_faces).to eq(%w[ back top bottom right ])
  end

  it "has optional photos of the inside of a front cover that opens sideways or flips up" do
    expect(Title::COVER_FACES).to eq(%w[ inner_left inner_right inner_top inner_bottom ])
    expect(Title.face_label("inner_left")).to eq("Inner left")
    expect(Title.face_label("inner_right")).to eq("Inner right")
    expect(Title.face_label("inner_top")).to eq("Inner top")
    expect(Title.face_label("inner_bottom")).to eq("Inner bottom")
  end

  it "includes the inside of the cover in the attached photos but never counts it as missing" do
    title = create(:title, front_image: image_upload("front.png"), inner_right_image: image_upload("front.png"))
    expect(title.attached_faces).to eq(%w[ front inner_right ])
    expect(title.missing_faces).to eq(%w[ back top bottom left right ])
  end

  it "has a flip cover once either inside photo is attached" do
    expect(create(:title, front_image: image_upload("front.png"))).not_to be_flip_cover
    expect(create(:title, inner_left_image: image_upload("front.png"))).to be_flip_cover
    expect(create(:title, inner_right_image: image_upload("front.png"))).to be_flip_cover
    expect(create(:title, inner_left_image: image_upload("front.png")).flip_cover).to eq(:side)
  end

  it "has a flip-up cover only once both inner top and inner bottom are attached" do
    expect(create(:title, inner_top_image: image_upload("front.png"))).not_to be_flip_cover
    expect(create(:title, inner_bottom_image: image_upload("front.png"))).not_to be_flip_cover
    expect(create(:title, inner_top_image: image_upload("front.png"), inner_bottom_image: image_upload("front.png")).flip_cover).to eq(:up)
  end

  it "opens upwards when it has photos for both kinds of cover" do
    title = create(:title, front_image: image_upload("front.png"), inner_left_image: image_upload("front.png"),
      inner_top_image: image_upload("front.png"), inner_bottom_image: image_upload("front.png"))
    expect(title.flip_cover).to eq(:up)
    expect(title.viewer_faces).to eq(%w[ front inner_top inner_bottom ])
  end

  it "keeps a half-photographed flip-up cover out of the 3D box" do
    title = create(:title, front_image: image_upload("front.png"), inner_left_image: image_upload("front.png"), inner_top_image: image_upload("front.png"))
    expect(title.flip_cover).to eq(:side)
    expect(title.viewer_faces).to eq(%w[ front inner_left ])
    expect(title.attached_faces).to eq(%w[ front inner_left inner_top ])
  end

  describe ".with_flip_cover" do
    it "finds titles whose 3D box opens" do
      side = create(:title, inner_right_image: image_upload("front.png"))
      up = create(:title, inner_top_image: image_upload("front.png"), inner_bottom_image: image_upload("front.png"))
      create(:title, inner_top_image: image_upload("front.png"))
      create(:title, front_image: image_upload("front.png"))

      expect(Title.with_flip_cover).to contain_exactly(side, up)
      expect(Title.with_flip_up_cover).to contain_exactly(up)
    end
  end

  describe "validation" do
    it "accepts JPEG, PNG and WebP images" do
      expect(build(:title, front_image: image_upload("front.png"))).to be_valid
    end

    it "accepts TIFF scans" do
      expect(build(:title, front_image: image_upload("scan-16bit.tif", content_type: "image/tiff"))).to be_valid
    end

    it "rejects files that aren't images" do
      title = build(:title, back_image: image_upload("notes.txt", content_type: "text/plain"))
      expect(title).not_to be_valid
      expect(title.errors[:back_image]).to include("must be a JPEG, PNG, WebP or TIFF image")
    end

    it "checks the inside of the cover too" do
      title = build(:title, inner_left_image: image_upload("notes.txt", content_type: "text/plain"))
      expect(title).not_to be_valid
      expect(title.errors[:inner_left_image]).to include("must be a JPEG, PNG, WebP or TIFF image")
    end

    it "rejects files over the size limit" do
      stub_const("Title::BoxFaces::MAX_FILE_SIZE", 1.kilobyte)
      title = build(:title, front_image: image_upload("front.png"))
      expect(title).not_to be_valid
      expect(title.errors[:front_image]).to include("must be smaller than 0 MB")
    end
  end

  describe "TIFF scans" do
    let(:title) { create(:title, front_image: image_upload("scan-16bit.tif", content_type: "image/tiff")) }

    it "keeps the uploaded scan untouched as the archival master" do
      blob = title.front_image.blob
      expect(blob.content_type).to eq("image/tiff")
      expect(blob.download).to eq(file_fixture("scan-16bit.tif").binread)
    end

    it "serves a large 8-bit sRGB JPEG made from the 16-bit scan" do
      variant = title.front_image.variant(:detail).processed
      expect(variant.image.blob.content_type).to eq("image/jpeg")

      image = variant.image.blob.open { |file| Vips::Image.new_from_file(file.path) }
      expect(image.format).to eq(:uchar)
      expect(image.interpretation).to eq(:srgb)
      expect([ image.width, image.height ]).to eq([ 46, 58 ])
    end

    it "makes web thumbnails rather than serving the TIFF" do
      %i[ thumb display ].each do |name|
        expect(title.front_image.variant(name).processed.image.blob.content_type).to eq("image/webp")
      end
    end

    it "limits the detail JPEG to a 4096px long edge" do
      expect(Title::VARIANTS[:detail]).to include(format: :jpeg, resize_to_limit: [ 4096, 4096, { export_profile: "srgb" } ])
    end
  end

  describe "#face_scans" do
    it "records each scan's size, file and resolution against the measured box" do
      title = create(:title, box_width_mm: 235, box_height_mm: 290, box_depth_mm: 70,
        front_image: image_upload("front.png"), left_image: image_upload("side.png"))
      title.front_image.analyze
      title.left_image.analyze

      front, left = title.face_scans
      expect(front).to have_attributes(face: "front", label: "Front", content_type: "image/png", width: 460, height: 580, dpi: 51)
      expect(front.byte_size).to be_positive
      expect(left).to have_attributes(label: "Left side", width: 120, height: 580, dpi: 51)
      expect(title.box_dimensions_source).to eq(:measured)
    end

    it "leaves the resolution out until the box is measured" do
      title = create(:title, front_image: image_upload("front.png"))
      title.front_image.analyze
      expect(title.face_scans.sole).to have_attributes(width: 460, dpi: nil)
      expect(title.box_dimensions_source).to eq(:photographed)
    end
  end

  describe "#box_dimensions" do
    it "uses measurements when all three are entered" do
      title = build(:title, box_width_mm: 235, box_height_mm: 290, box_depth_mm: 70)
      expect(title.box_dimensions).to eq(width: 235, height: 290, depth: 70)
    end

    it "works out the depth from the front and side photos" do
      title = create(:title, front_image: image_upload("front.png"), left_image: image_upload("side.png"))
      title.front_image.analyze
      title.left_image.analyze

      expect(title.box_dimensions).to eq(width: 460, height: 580, depth: 120)
    end

    it "falls back to typical big box proportions" do
      expect(build(:title).box_dimensions).to eq(Title::DEFAULT_DIMENSIONS)
    end

    it "falls back to typical small box proportions for a small box" do
      expect(build(:title, :small_box).box_dimensions).to eq(width: 190, height: 235, depth: 45)
    end
  end
end
