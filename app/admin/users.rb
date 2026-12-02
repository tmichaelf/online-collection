ActiveAdmin.register User do
  menu priority: 3
  actions :index, :edit, :update, :destroy
  config.sort_order = "username_asc"

  permit_params :username, :email, :superadmin

  config.clear_action_items!

  filter :username_cont, label: "Username"
  filter :email_cont, label: "Email address"
  filter :superadmin, as: :select, label: "Role", collection: [ [ "Superadmin", true ], [ "Collector", false ] ]

  index title: "Users", download_links: false do
    column :username do |user|
      link_to user.username, collector_path(user)
    end
    column :email
    column "Steam" do |user|
      user.steam? ? "Connected" : ""
    end
    column "Titles" do |user|
      user.collection_items.size
    end
    column "Role", sortable: :superadmin do |user|
      user.superadmin? ? "Superadmin" : "Collector"
    end
    actions defaults: false, class: "admin-table__actions" do |user|
      item "Edit", edit_admin_user_path(user)
    end
  end

  form partial: "form", title: ->(user) { user.username }

  controller do
    before_action :protect_current_superadmin, only: %i[ update destroy ]

    def scoped_collection
      super.includes(:collection_items)
    end

    # Users are found by username, which is what their links use.
    def find_resource
      scoped_collection.find_by!(username: params[:id])
    end

    def update
      update! do |success, _failure|
        success.html { redirect_to admin_users_path, notice: "#{resource.username} was updated." }
      end
    end

    def destroy
      resource.destroy
      redirect_to admin_users_path, notice: "#{resource.username} and their collection were deleted.", status: :see_other
    end

    private
      # Superadmins manage their own account elsewhere, so they can't lock themselves out here.
      def protect_current_superadmin
        if resource == current_user && (action_name == "destroy" || params.dig(:user, :superadmin) == "0")
          redirect_to admin_users_path, alert: "You can't remove your own superadmin access or delete your own account here.", status: :see_other
        end
      end
  end
end
