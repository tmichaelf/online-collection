require "rails_helper"

RSpec.describe "Wants", type: :request do
  let(:user) { create(:user) }
  let(:title) { create(:title) }

  it "requires signing in" do
    post title_want_path(title)
    expect(response).to redirect_to(new_user_session_path)
  end

  context "when signed in" do
    before { sign_in user }

    it "adds a title to the wantlist" do
      expect { post title_want_path(title) }.to change { user.wants.count }.by(1)
      expect(user.wants.last.title).to eq(title)
      expect(response).to redirect_to(polymorphic_path(title))
      expect(flash[:notice]).to eq("Added to your wantlist.")
    end

    it "won't want the same title twice" do
      create(:want, user: user, title: title)
      expect { post title_want_path(title) }.not_to change(Want, :count)
      expect(flash[:alert]).to eq("Title is already on this wantlist")
    end

    it "won't want a title already in the collection" do
      create(:collection_item, user: user, title: title)
      expect { post title_want_path(title) }.not_to change(Want, :count)
      expect(flash[:alert]).to eq("Title is already in this collection")
    end

    it "removes a title from the wantlist and goes back where it came from" do
      create(:want, user: user, title: title)
      expect {
        delete title_want_path(title), headers: { "HTTP_REFERER" => collector_wantlist_url(user) }
      }.to change(Want, :count).by(-1)
      expect(response).to redirect_to(collector_wantlist_url(user))
      expect(response).to have_http_status(:see_other)
    end

    it "takes the title off the wantlist when it's added to the collection" do
      create(:want, user: user, title: title)
      expect {
        post title_collection_item_path(title), params: { collection_item: { condition: "complete" } }
      }.to change { user.wants.count }.from(1).to(0)
    end

    it "can't remove someone else's want" do
      other_want = create(:want, title: title)
      delete title_want_path(title)
      expect(response).to have_http_status(:not_found)
      expect(Want.exists?(other_want.id)).to be(true)
    end

    it "ignores a user_id sent with a want" do
      bob = create(:user)
      post title_want_path(title), params: { want: { user_id: bob.id } }
      expect(user.wants.where(title: title)).to exist
      expect(bob.wants).to be_empty
    end
  end
end
