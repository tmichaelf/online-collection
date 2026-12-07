require "rails_helper"

RSpec.describe Title::Visibility do
  def photo
    Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png")
  end

  let!(:complete) { create(:title, **Title::FACES.to_h { |face| [ Title.face_attribute(face), photo ] }) }
  let!(:partial) { create(:title, back_image: photo) }
  let!(:cover_only) { create(:title, inner_left_image: photo) }
  let!(:bare) { create(:title) }
  let(:collector) { create(:user) }
  let(:superadmin) { create(:user, :superadmin) }

  it "shows every title while the setting is left at every title" do
    expect(Title.visible_to(nil)).to contain_exactly(complete, partial, cover_only, bare)
  end

  it "hides titles with no photo of any side when set to photographed titles" do
    Setting.instance.update!(title_visibility: "photographed")

    expect(Title.visible_to(nil)).to contain_exactly(complete, partial)
    expect(Title.visible_to(collector)).to contain_exactly(complete, partial)
    expect(bare.visible_to?(collector)).to be(false)
    expect(partial.visible_to?(collector)).to be(true)
  end

  it "hides titles missing any side when set to fully photographed titles" do
    Setting.instance.update!(title_visibility: "fully_photographed")

    expect(Title.visible_to(nil)).to contain_exactly(complete)
  end

  it "always shows superadmins every title" do
    Setting.instance.update!(title_visibility: "fully_photographed")

    expect(Title.visible_to(superadmin)).to contain_exactly(complete, partial, cover_only, bare)
    expect(bare.visible_to?(superadmin)).to be(true)
  end
end
