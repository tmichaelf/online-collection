# Every collector's computers in one list, so superadmins can find and tidy any of them. Editing
# happens on the collector's own pages (/collectors/:username/computers/:id/edit), which let
# superadmins in, so there's one form to keep up.
ActiveAdmin.register Computer do
  menu priority: 4
  actions :index, :destroy
  config.sort_order = "name_asc"
  config.clear_action_items!

  filter :name_cont, label: "Name"
  filter :manufacturer_cont, label: "Maker"
  filter :user_username_cont, label: "Collector"
  filter :status, as: :select, label: "Status", collection: -> { ComputerStatusBadgeComponent.options }
  filter :release_year_eq, label: "Year"

  index title: "Computers", download_links: false do
    column "Photo", class: "admin-table__cover" do |computer|
      render ComputerPhotoComponent.new(computer: computer)
    end
    column :name, sortable: :name do |computer|
      link_to computer.name, collector_computer_path(computer.user, computer)
    end
    column "Collector", sortable: "users.username" do |computer|
      link_to computer.user.username, collector_computers_path(computer.user)
    end
    column "Maker", :manufacturer
    column "Year", :release_year, sortable: :release_year
    column "Processor", :cpu
    column "Status", sortable: :status do |computer|
      render ComputerStatusBadgeComponent.new(status: computer.status)
    end
    actions defaults: false, class: "admin-table__actions" do |computer|
      item "Edit", edit_collector_computer_path(computer.user, computer)
      item "View", collector_computer_path(computer.user, computer)
      item "Delete", admin_computer_path(computer), method: :delete, data: { confirm: "Delete #{computer.name} from #{computer.user.username}'s collection?" }
    end
  end

  controller do
    def scoped_collection
      super.includes(:user).with_attached_photo.references(:user)
    end

    def destroy
      resource.destroy
      redirect_to admin_computers_path, notice: "#{resource.name} was deleted.", status: :see_other
    end
  end
end
