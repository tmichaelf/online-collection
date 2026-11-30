# Refreshes an existing title's game details from the game databases, at
# /admin/titles/:title_id/metadata_refresh. GET looks the game up and shows what would
# change (or asks which game it is); POST saves the fields ticked.
ActiveAdmin.register_page "Metadata Refresh" do
  belongs_to :title
  navigation_menu :default
  menu false

  content title: "Refresh metadata" do
    render "admin/titles/metadata_refresh"
  end

  action_item :back do
    link_to "Back to #{parent.name}", edit_admin_title_path(parent)
  end

  controller do
    before_action :set_title
    before_action :look_up_game, only: :index

    def create
      refresh = Title::MetadataRefresh.new(@title, game_id: params.expect(:game_id))

      if refresh.apply(Array(params[:fields]))
        redirect_to edit_admin_title_path(@title), notice: updated_notice(refresh), status: :see_other
      else
        redirect_to edit_admin_title_path(@title), alert: "Couldn't save the new details: #{@title.errors.full_messages.to_sentence}", status: :see_other
      end
    rescue GameMetadata::Error
      redirect_to admin_title_metadata_refresh_path(@title), alert: "The game database didn't answer. Try again in a moment.", status: :see_other
    end

    private
      def set_title
        @title = parent
      end

      def look_up_game
        @refresh = Title::MetadataRefresh.new(@title, game_id: params[:game_id])
        @picking = params[:pick].present? || @refresh.game.nil?
      rescue GameMetadata::Error => error
        Rails.logger.warn("[MetadataRefresh] #{@title.name}: #{error.message}")
        @failed = true
      end

      # "themes" or "IGDB link": lower case unless the name starts with an acronym.
      def label(attribute)
        name = Title.human_attribute_name(attribute)
        name.match?(/\A[A-Z]{2}/) ? name : name.downcase
      end

      def updated_notice(refresh)
        return "Nothing was changed." if refresh.applied.empty?
        "Updated #{refresh.applied.map { |change| label(change.attribute) }.to_sentence} from #{refresh.game.source}."
      end
  end
end
