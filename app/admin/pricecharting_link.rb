# Links a title to its game on PriceCharting, at /admin/titles/:title_id/pricecharting_link.
# GET shows a live search of PriceCharting's PC games (through Scrappa), closest to the title
# first, with a price preview for each; ?q= searches that instead of the title's name. POST
# saves the game picked, or a pasted link, and refreshes the title's prices from it.
ActiveAdmin.register_page "PriceCharting Link" do
  belongs_to :title
  navigation_menu :default
  menu false

  content title: "Find on PriceCharting" do
    render "admin/titles/pricecharting_link"
  end

  action_item :back do
    link_to "Back to #{parent.name}", edit_admin_title_path(parent, anchor: "title-market-value")
  end

  controller do
    before_action :set_title

    def index
      @suggestions = PriceGuide::PriceCharting.suggested_queries(@title)
      @query = params[:q].to_s.squish.presence || @suggestions.first
      @candidates = PriceGuide::PriceCharting.candidates(@title, query: params[:q].presence)
    rescue PriceGuide::Error => error
      Rails.logger.warn("[PriceChartingLink] #{@title.name}: #{error.message}")
      @candidates = []
      @failed = error.message
    end

    def create
      unless @title.update(pricecharting_id: params[:pricecharting_id].presence)
        return redirect_to admin_title_pricecharting_link_path(@title), alert: @title.errors.full_messages.to_sentence, status: :see_other
      end

      TitlePrice.where(title: @title, source: "pricecharting").delete_all
      notice =
        if @title.pricecharting_id
          refresh = Title::PriceRefresh.new(@title, sources: [ PriceGuide::PriceCharting ])
          refresh.save
          "Linked #{@title.name} to PriceCharting. #{refresh.summary}."
        else
          "Removed the PriceCharting link and its prices."
        end
      redirect_to edit_admin_title_path(@title, anchor: "title-market-value"), notice:, status: :see_other
    end

    private
      def set_title
        @title = parent
      end
  end
end
