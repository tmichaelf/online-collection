# Backs the title search on the admin dashboard (Admin::TitleSearchComponent). It answers the
# search form's Turbo Frame with the first few titles whose name matches. A search sent
# without the frame, such as with JavaScript off, goes to the full title list instead.
class Admin::TitleSearchesController < Admin::BaseController
  LIMIT = 8

  def index
    @query = params[:q].to_s.squish
    return redirect_to admin_titles_path(**full_list_params) unless turbo_frame_request?

    matches = Title.named_like(@query)
    @titles = matches.limit(LIMIT).with_attached_front_image.to_a
    @total = @titles.size < LIMIT ? @titles.size : matches.count
  end

  private
    def full_list_params
      @query.present? ? { q: { name_cont: @query } } : {}
    end
end
