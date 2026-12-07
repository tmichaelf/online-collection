require "rails_helper"

RSpec.describe "Admin settings", type: :request do
  it "turns away collectors who aren't superadmins" do
    sign_in create(:user)

    get admin_settings_path
    expect(response).to redirect_to(root_path)

    patch admin_settings_update_path, params: { setting: { title_visibility: "photographed" } }
    expect(response).to redirect_to(root_path)
    expect(Setting.instance).to be_every_title
  end

  it "shows superadmins the settings and how many titles are hidden" do
    create(:title)
    Setting.instance.update!(title_visibility: "photographed")
    sign_in create(:user, :superadmin)

    get admin_settings_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Titles visitors can see")
    expect(response.body).to include('<option selected="selected" value="photographed">Only titles with at least one box photo</option>')
    expect(response.body).to include("1 title</strong> hidden from visitors")
  end

  it "lists Settings in the admin menu" do
    sign_in create(:user, :superadmin)
    get admin_root_path
    expect(response.body).to include(%(href="#{admin_settings_path}"))
  end

  it "saves a new title visibility" do
    sign_in create(:user, :superadmin)

    patch admin_settings_update_path, params: { setting: { title_visibility: "fully_photographed" } }

    expect(response).to redirect_to(admin_settings_path)
    expect(Setting.instance).to be_fully_photographed
    follow_redirect!
    expect(response.body).to include("Settings saved.")
  end

  it "refuses an unknown title visibility" do
    sign_in create(:user, :superadmin)

    patch admin_settings_update_path, params: { setting: { title_visibility: "nonsense" } }

    expect(response).to redirect_to(admin_settings_path)
    expect(Setting.instance).to be_every_title
  end
end
