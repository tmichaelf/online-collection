# The Refresh prices button on the admin title form: fetches the title's prices now rather than
# waiting for the next bin/rails titles:refresh_prices. When PriceCharting can't tell which game
# the title is, it goes on to the Find on PriceCharting page to pick one.
class Admin::Titles::PriceRefreshesController < Admin::BaseController
  include TitleScoped

  def create
    refresh = Title::PriceRefresh.new(@title)
    refresh.save

    message = refresh.summary.presence || "No price sources are set up."
    flash_type = refresh.result == :updated ? :notice : :alert

    if refresh.needs_pricecharting_pick?
      redirect_to admin_title_pricecharting_link_path(@title), flash_type => message, status: :see_other
    else
      redirect_to edit_admin_title_path(@title, anchor: "title-market-value"), flash_type => message, status: :see_other
    end
  end
end
