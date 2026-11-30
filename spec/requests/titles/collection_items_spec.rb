require "rails_helper"

RSpec.describe "Collection items", type: :request do
  let(:user) { create(:user) }
  let(:title) { create(:title) }

  it "requires signing in" do
    post title_collection_item_path(title), params: { collection_item: { condition: "complete" } }
    expect(response).to redirect_to(new_session_path)
  end

  context "when signed in" do
    before { sign_in_as user }

    it "adds a title to the collection" do
      expect {
        post title_collection_item_path(title), params: { collection_item: { condition: "sealed" } }
      }.to change { user.collection_items.count }.by(1)
      expect(user.collection_items.last).to be_sealed
      expect(user.collection_items.last.title).to eq(title)
      expect(response).to redirect_to(polymorphic_path(title))
    end

    it "won't add the same title twice" do
      create(:collection_item, user: user, title: title)
      expect {
        post title_collection_item_path(title), params: { collection_item: { condition: "sealed" } }
      }.not_to change(CollectionItem, :count)
      expect(response).to redirect_to(polymorphic_path(title))
    end

    it "updates the condition" do
      item = create(:collection_item, user: user, title: title)
      patch title_collection_item_path(title), params: { collection_item: { condition: "box_only" } }
      expect(item.reload).to be_box_only
    end

    it "saves rich text notes with a new copy" do
      post title_collection_item_path(title), params: { collection_item: { condition: "complete", notes: "<div>Great <strong>manual</strong></div>" } }
      expect(user.collection_items.last.notes.body.to_html).to include("<strong>manual</strong>")
    end

    it "updates the notes" do
      item = create(:collection_item, user: user, title: title, notes: "<div>First thoughts</div>")
      patch title_collection_item_path(title), params: { collection_item: { condition: "complete", notes: "<div>Second thoughts</div>" } }
      expect(item.reload.notes.to_plain_text).to eq("Second thoughts")
    end

    it "removes a title" do
      create(:collection_item, user: user, title: title)
      expect { delete title_collection_item_path(title) }.to change(CollectionItem, :count).by(-1)
      expect(response).to redirect_to(polymorphic_path(title))
    end

    it "can't change someone else's collection" do
      other_item = create(:collection_item, title: title)
      delete title_collection_item_path(title)
      expect(response).to have_http_status(:not_found)
      expect(CollectionItem.exists?(other_item.id)).to be(true)
    end

    it "won't let even a superadmin edit someone else's copy" do
      sign_in_as create(:user, :superadmin)
      other_item = create(:collection_item, title: title, condition: "complete", notes: "<div>Mine</div>")
      patch title_collection_item_path(title), params: { collection_item: { condition: "box_only", notes: "<div>Theirs</div>" } }
      expect(response).to have_http_status(:not_found)
      expect(other_item.reload).to be_complete
      expect(other_item.notes.to_plain_text).to eq("Mine")
    end
  end
end
