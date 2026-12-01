require "rails_helper"

RSpec.describe Want, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:title) }

  it "allows a title only once per wantlist" do
    want = create(:want)
    duplicate = build(:want, user: want.user, title: want.title)
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:title_id]).to include("is already on this wantlist")
  end

  it "lets different collectors want the same title" do
    want = create(:want)
    expect(build(:want, title: want.title)).to be_valid
  end

  it "won't let a collector want a title they already own" do
    item = create(:collection_item)
    want = build(:want, user: item.user, title: item.title)
    expect(want).not_to be_valid
    expect(want.errors.full_messages).to include("Title is already in this collection")
  end

  it "comes off the wantlist when the collector adds the title to their collection" do
    want = create(:want)
    other_want = create(:want, title: want.title)

    create(:collection_item, user: want.user, title: want.title)

    expect(Want.exists?(want.id)).to be(false)
    expect(Want.exists?(other_want.id)).to be(true)
  end

  it "goes with the collector's account" do
    want = create(:want)
    want.user.destroy
    expect(Want.exists?(want.id)).to be(false)
  end

  it "goes when the title is deleted from the archive" do
    want = create(:want)
    want.title.destroy
    expect(Want.exists?(want.id)).to be(false)
  end
end
