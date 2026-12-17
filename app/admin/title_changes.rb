# Recent changes to every title, at /admin/title_changes, newest first. Deleted titles show
# here too, since their own history page is gone with them.
ActiveAdmin.register_page "Title Changes" do
  menu priority: 6, label: "Changes"

  content title: "Title changes" do
    render "admin/title_changes/changes"
  end

  controller do
    before_action { @pagination = Pagination.new(Title.changes_log, page: params[:page], per_page: 25) }
  end
end
