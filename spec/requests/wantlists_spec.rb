require "rails_helper"

RSpec.describe "Wantlists", type: :request do
  let(:collector) { create(:user, username: "michael") }

  it "shows a collector's wantlist to visitors, in title order, without remove buttons" do
    create(:want, user: collector, title: create(:title, name: "Ultima VII"))
    create(:want, user: collector, title: create(:title, name: "Darklands"))
    create(:want, title: create(:title, name: "Someone Else's Want"))

    get collector_wantlist_path(collector)

    expect(response).to have_http_status(:ok)
    names = Nokogiri::HTML(response.body).css(".title-card__name").map(&:text)
    expect(names).to eq([ "Darklands", "Ultima VII" ])
    expect(response.body).not_to include("Remove Darklands from my wantlist")
  end

  it "lets collectors take titles off their own wantlist from it" do
    create(:want, user: collector, title: create(:title, name: "Darklands"))
    sign_in collector

    get collector_wantlist_path(collector)

    expect(response.body).to include("Remove Darklands from my wantlist")
  end

  it "doesn't offer remove buttons on another collector's wantlist" do
    create(:want, user: collector, title: create(:title, name: "Darklands"))
    sign_in create(:user)

    get collector_wantlist_path(collector)

    expect(response.body).not_to include("Remove Darklands from my wantlist")
  end

  it "says when the wantlist is empty" do
    get collector_wantlist_path(collector)
    expect(response.body).to include("Nothing on this wantlist yet.")
  end

  it "is not found for an unknown collector" do
    get collector_wantlist_path("nobody")
    expect(response).to have_http_status(:not_found)
  end
end
