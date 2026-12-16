# The admin area at /admin, built on ActiveAdmin. Its pages are registered in app/admin.
#
# ActiveAdmin's own Tailwind stylesheet is not built or loaded. The layout and partials in
# app/views/layouts/active_admin.html.erb and app/views/active_admin are rewritten to use the
# archive theme, and pages/active_admin.css styles the markup ActiveAdmin generates.
ActiveAdmin.setup do |config|
  config.site_title = "Game Box Archive"

  # Superadmins sign in through the app's own sessions; there is no separate admin user model.
  # Both methods live in the Authentication concern.
  config.authentication_method = :authenticate_superadmin!
  config.current_user_method = :current_user
  config.logout_link_path = :destroy_user_session_path

  config.root_to = "dashboard#index"
  config.comments = false
  config.batch_actions = false
  config.breadcrumb = false
  config.filter_attributes = [ :password, :password_confirmation, :password_digest ]
  config.localize_format = :long
  config.default_per_page = 50
end
