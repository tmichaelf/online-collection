class TitlesController < ApplicationController
  skip_before_action :authenticate_user!

  def index
    @filters = filter_params
    @filter_options = Title.filter_options
    @pagination = Pagination.new(shelved_titles, page: params[:page])
    @titles = @pagination.records.with_attached_front_image.with_cover_face_attachments
  end

  def show
    @title = Title.with_attached_faces.includes(:base_title).find(params.expect(:id))
    return redirect_to(polymorphic_url(@title, request.query_parameters), status: :moved_permanently) unless canonical_title_url?

    if user_signed_in?
      @collection_item = current_user.collection_items.find_by(title: @title)
      @want = current_user.wants.find_by(title: @title) unless @collection_item
    end
  end

  private
    # Old /titles/2-caesar-iii links, and links with a missing or out-of-date slug, find the
    # title by its id and are sent on to the one canonical link.
    def canonical_title_url?
      params[:id] == @title.id.to_s && params[:slug] == @title.slug
    end

    def filter_params
      params.permit(:q, :publisher, :genre, :platform, :decade, :sort).compact_blank.to_h
    end

    def shelved_titles
      Title.search(**search_arguments).shelved_by_year(newest_first: @filters["sort"] == "newest")
    end

    def search_arguments
      @filters.symbolize_keys.transform_keys { |key| key == :q ? :query : key }
    end
end
