# Site-wide settings, stored in the single Setting row. Superadmin-only, like the rest of /admin.
ActiveAdmin.register_page "Settings" do
  menu priority: 5

  content title: "Settings" do
    render "admin/settings/form", setting: Setting.instance
  end

  page_action :update, method: :patch do
    setting = Setting.instance
    if setting.update(params.expect(setting: %i[ title_visibility ]))
      redirect_to admin_settings_path, notice: "Settings saved.", status: :see_other
    else
      redirect_to admin_settings_path, alert: setting.errors.full_messages.to_sentence, status: :see_other
    end
  end
end
