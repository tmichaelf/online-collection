# A PriceCharting game's prices, loaded into its search result on the Find on PriceCharting
# page when the admin presses Preview prices, and the linked game's name and prices (?named=1). Spends one Scrappa credit per game per day.
class Admin::Titles::PricechartingPreviewsController < Admin::BaseController
  include TitleScoped

  def show
    product = PriceGuide::PriceCharting::Product.new(id: params.expect(:id), name: "")
    raise ActionController::BadRequest, "not a PC game" unless product.id.start_with?(PriceGuide::PriceCharting::PC_GAMES)

    @frame = params[:frame].presence || "pricecharting_preview_#{product.id.parameterize}"
    @preview =
      begin
        named, quotes = PriceGuide::PriceCharting.details(product)
        Admin::PricechartingPreviewComponent.new(quotes:, product: (named if params[:named]))
      rescue PriceGuide::Error => error
        Rails.logger.warn("[PriceChartingPreview] #{product.id}: #{error.message}")
        Admin::PricechartingPreviewComponent.new(quotes: [], product: (product.with(name: product.id) if params[:named]), failed: true)
      end

    render :show, layout: false
  end
end
