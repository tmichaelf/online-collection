# Links a title to its game on the Steam store, at /admin/titles/:title_id/steam_link.
# GET searches the store and lists what it found; POST saves the game picked.
ActiveAdmin.register_page "Steam Link" do
  belongs_to :title
  navigation_menu :default
  menu false

  content title: "Find on Steam" do
    render "admin/titles/steam_link"
  end

  action_item :back do
    link_to "Back to #{parent.name}", edit_admin_title_path(parent)
  end

  controller do
    before_action :set_title

    def index
      @link = Title::SteamLink.new(@title)
      @link.candidates
    rescue GameMetadata::Error => error
      Rails.logger.warn("[SteamLink] #{@title.name}: #{error.message}")
      @failed = true
    end

    def create
      if @title.update(steam_app_id: params[:steam_app_id].presence)
        notice = @title.steam_app_id ? "Linked #{@title.name} to its Steam page." : "Removed the Steam link."
        redirect_to edit_admin_title_path(@title), notice:, status: :see_other
      else
        redirect_to admin_title_steam_link_path(@title), alert: @title.errors.full_messages.to_sentence, status: :see_other
      end
    end

    private
      def set_title
        @title = parent
      end
  end
end
