# Backs the typeahead on the title index's search box (TitleFiltersComponent). It answers the
# box's Turbo Frame with the first few titles matching what's typed, within the filters already
# chosen, each linking to its page; the sort only carries over to the "See all" link. Visitors only get the titles the Settings page lets them see.
# A request without the frame, such as with JavaScript off, goes to the filtered title index instead.
class TitleSearchesController < ApplicationController
  LIMIT = 8

  skip_before_action :authenticate_user!

  def index
    @filters = params.permit(:q, :box_format, :publisher, :genre, :platform, :decade, :sort).compact_blank.to_h
    @query = @filters["q"].to_s.squish
    return redirect_to titles_path(@filters) unless turbo_frame_request?

    matches = Title.visible_to(current_user).search(query: @query, **@filters.except("q", "sort").symbolize_keys)
    @titles = @query.present? ? matches.limit(LIMIT).with_attached_front_image.to_a : []
    @total = @titles.size < LIMIT ? @titles.size : matches.unscope(:order).count
  end
end
