# A title's change history, at /admin/titles/:title_id/history: every saved edit, newest first,
# with who made it and each field before and after. PaperTrail keeps the versions (Title::History).
ActiveAdmin.register_page "History" do
  belongs_to :title
  navigation_menu :default
  menu false

  content title: proc { "History of #{parent.name}" } do
    render "admin/titles/history"
  end

  action_item :back do
    link_to "Back to #{parent.name}", edit_admin_title_path(parent)
  end

  action_item :all_changes do
    link_to "All title changes", admin_title_changes_path, class: "button button--ghost"
  end

  controller do
    before_action { @pagination = Pagination.new(parent.change_log, page: params[:page], per_page: 25) }
  end
end
