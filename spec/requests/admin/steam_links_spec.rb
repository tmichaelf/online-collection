require "rails_helper"

RSpec.describe "Admin Steam links", type: :request do
  let(:title) { create(:title, name: "Caesar III", publisher: "Sierra") }
  let(:caesar) { GameMetadata::Steam::App.new(app_id: 517790, name: "Caesar™ 3", publishers: [ "Activision" ], developers: [ "Impressions Games" ]) }

  it "is closed to collectors who aren't superadmins" do
    sign_in create(:user)

    get admin_title_steam_link_path(title)
    expect(response).to redirect_to(root_path)

    post admin_title_steam_link_path(title), params: { steam_app_id: 517790 }
    expect(title.reload.steam_app_id).to be_nil
  end

  context "as a superadmin" do
    before { sign_in create(:user, :superadmin) }

    it "links to the page from the title's edit page" do
      get edit_admin_title_path(title)
      expect(response.body).to include("Find on Steam", admin_title_steam_link_path(title))
    end

    it "lists what the store found and links the game picked" do
      allow(GameMetadata::Steam).to receive(:search).with("Caesar III").and_return([ caesar ])

      get admin_title_steam_link_path(title)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("This looks like the one", "Caesar™ 3", "Activision · Impressions Games", "https://store.steampowered.com/app/517790/")

      post admin_title_steam_link_path(title), params: { steam_app_id: 517790 }
      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(flash[:notice]).to eq("Linked Caesar III to its Steam page.")
      expect(title.reload.steam_app_id).to eq(517790)
    end

    it "removes the link" do
      title.update!(steam_app_id: 517790)
      post admin_title_steam_link_path(title), params: { steam_app_id: "" }
      expect(title.reload.steam_app_id).to be_nil
    end

    it "says when nothing was found or the store is down" do
      allow(GameMetadata::Steam).to receive(:search).and_return([])
      get admin_title_steam_link_path(title)
      expect(response.body).to include("Nothing on the Steam store matched “Caesar III”")

      allow(GameMetadata::Steam).to receive(:search).and_raise(GameMetadata::Error)
      get admin_title_steam_link_path(title)
      expect(response.body).to include("Couldn't reach the Steam store just now.")
    end

    it "saves a pasted store link from the title form" do
      patch admin_title_path(title), params: { title: { steam_app_id: "https://store.steampowered.com/app/517790/Caesar_3/" } }
      expect(title.reload.steam_app_id).to eq(517790)
    end
  end
end
