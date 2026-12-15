class TitlesController < ApplicationController
  skip_before_action :authenticate_user!

  # How many spines, picked at random, stand in the strip of the spine wall banner.
  SPINE_PREVIEW_SIZE = 40

  def index
    @filters = filter_params
    @box_format = @filters["box_format"] || Title::DEFAULT_SHELVED_FORMAT
    # Until the archive holds a small box, the index looks as it always has: no tabs.
    @box_format_tabs = @filters.key?("box_format") || visible_titles.small_box.exists?
    @box_format_counts = visible_titles.search(**search_arguments.except(:box_format, :sort)).box_format_counts
    @filter_options = visible_titles.boxed_as(@box_format).filter_options
    @pagination = Pagination.new(shelved_titles, page: params[:page])
    @titles = @pagination.records.with_attached_front_image.with_cover_face_attachments
    @hidden_title_ids = hidden_from_visitors.where(id: @titles.map(&:id)).ids
    spines = visible_titles.with_face_photo("left")
    @spine_count = spines.count
    @spine_preview = spines.with_attached_left_image.order(Arel.sql("RANDOM()")).limit(SPINE_PREVIEW_SIZE)
  end

  def show
    # A title hidden by the Settings page is not found, as if it weren't in the archive.
    @title = visible_titles.with_attached_faces.includes(:base_title).find(params.expect(:id))
    return redirect_to(polymorphic_url(@title, request.query_parameters), status: :moved_permanently) unless canonical_title_url?

    if user_signed_in?
      @collection_item = current_user.collection_items.find_by(title: @title)
      @want = current_user.wants.find_by(title: @title) unless @collection_item
    end
  end

  private
    # The titles visitors can't see, which superadmins still do, so their pages tag them.
    def hidden_from_visitors
      current_user&.superadmin? ? Title.where.not(id: Title.visible_to(nil).select(:id)) : Title.none
    end
    helper_method :hidden_from_visitors

    # Every title for superadmins; for everyone else, those the Settings page lets visitors see.
    def visible_titles
      Title.visible_to(current_user)
    end

    # Old /titles/2-caesar-iii links, and links with a missing or out-of-date slug, find the
    # title by its id and are sent on to the one canonical link.
    def canonical_title_url?
      params[:id] == @title.id.to_s && params[:slug] == @title.slug
    end

    # box_format is kept only when it names a format, so a made-up one shows the big boxes.
    def filter_params
      filters = params.permit(:q, :box_format, :publisher, :genre, :platform, :decade, :sort).compact_blank.to_h
      filters.delete("box_format") unless filters["box_format"].in?(Title.box_formats.keys)
      filters
    end

    # The index shows one box format at a time: big boxes unless small boxes are asked for.
    def shelved_titles
      visible_titles.search(**search_arguments.except(:box_format), box_format: @box_format).shelved_by_year(newest_first: @filters["sort"] == "newest")
    end

    def search_arguments
      @filters.symbolize_keys.transform_keys { |key| key == :q ? :query : key }
    end
end
