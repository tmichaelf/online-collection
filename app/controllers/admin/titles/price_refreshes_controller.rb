# The Refresh prices button on the admin title form: fetches the title's prices now rather than
# waiting for the next bin/rails titles:refresh_prices.
class Admin::Titles::PriceRefreshesController < Admin::BaseController
  include TitleScoped

  def create
    refresh = Title::PriceRefresh.new(@title)
    refresh.save

    message = refresh.results.map { |source, result| "#{TitlePrice.source_label(source)}: #{RESULTS.fetch(result)}" }.to_sentence
    flash_type = refresh.result == :updated ? :notice : :alert
    redirect_to edit_admin_title_path(@title, anchor: "title-market-value"), flash_type => message.presence || "No price sources are set up.", status: :see_other
  end

  RESULTS = {
    updated: "prices updated",
    unmatched: "no matching game found",
    failed: "couldn't be reached, so its earlier prices were kept"
  }.freeze
end
