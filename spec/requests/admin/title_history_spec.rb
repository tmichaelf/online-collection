require "rails_helper"

RSpec.describe "Admin title history", type: :request, versioning: true do
  let(:admin) { create(:user, :superadmin, username: "fretts") }
  let(:title) { create(:title, name: "Doom", publisher: "id Software") }

  it "is closed to collectors who aren't superadmins" do
    sign_in create(:user)

    get admin_title_history_path(title)
    expect(response).to redirect_to(root_path)

    get admin_title_changes_path
    expect(response).to redirect_to(root_path)
  end

  context "as a superadmin" do
    before { sign_in admin }

    it "records who saved the title form, and shows it on the title's history" do
      patch admin_title_path(title), params: { title: { publisher: "GT Interactive" } }

      expect(title.versions.last.whodunnit).to eq(admin.id.to_s)

      get admin_title_history_path(title)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("History of Doom", "Edited", "fretts", "Publisher", "id Software", "GT Interactive", "Added")
    end

    it "links to the history from the edit page, with the last few changes in the sidebar" do
      title.update!(genre: "Shooter")

      get edit_admin_title_path(title)
      expect(response.body).to include(admin_title_history_path(title), "Recent changes", "Edited genre")
    end

    it "lists changes to every title, deleted ones included" do
      title.update!(genre: "Shooter")
      caesar = create(:title, name: "Caesar III").tap(&:destroy!)

      get admin_title_changes_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Title changes", "Deleted", "Caesar III", admin_title_history_path(title))
      expect(response.body).not_to include(admin_title_history_path(caesar.id))
    end

    it "says when nothing has been recorded yet" do
      PaperTrail.request(enabled: false) { title }

      get admin_title_history_path(title)
      expect(response.body).to include("No changes recorded yet")
    end
  end
end
