# The live search on the Find on PriceCharting page: answers its results Turbo Frame with the PC
# games PriceCharting has for the query, closest to the title first. Each new query spends one
# Scrappa credit; repeats within a day come from the cache. Without the frame (JavaScript off)
# it goes back to the page, which searches the query itself.
class Admin::Titles::PricechartingSearchesController < Admin::BaseController
  include TitleScoped

  MINIMUM_QUERY = 2

  def show
    @query = params[:q].to_s.squish
    return redirect_to admin_title_pricecharting_link_path(@title, q: @query.presence) unless turbo_frame_request?

    candidates = @query.length >= MINIMUM_QUERY ? PriceGuide::PriceCharting.candidates(@title, query: @query) : []
    render_results candidates
  rescue PriceGuide::Error => error
    Rails.logger.warn("[PriceChartingSearch] #{@query}: #{error.message}")
    render_results [], failed: error.message
  end

  private
    def render_results(candidates, failed: false)
      @results = Admin::PricechartingResultsComponent.new(title: @title, query: @query.length >= MINIMUM_QUERY ? @query : "", candidates:, failed:)
      render :show, layout: false
    end
end
