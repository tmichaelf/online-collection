class TitleCardComponent < ApplicationComponent
  with_collection_parameter :title

  # Expansions carry an "Expansion" tag on their cover, on every shelf, and small boxes a
  # "Small box" tag, unless show_box_format is off (as on the index's small box shelves).
  # show_flip_cover marks titles whose box cover opens in the 3D viewer. Load the titles
  # with_cover_face_attachments to keep that to one query per kind of cover photo.
  # hidden tags a title that visitors can't see (see Title::Visibility), for superadmins, who still do.
  def initialize(title:, condition: nil, show_flip_cover: false, hidden: false, show_box_format: true)
    @title = title
    @show_box_format = show_box_format
    @condition = condition
    @show_flip_cover = show_flip_cover
    @hidden = hidden
  end

  private
    attr_reader :title, :condition

    def flip_cover
      title.flip_cover if @show_flip_cover
    end

    def flip_cover_label
      flip_cover == :up ? "Flip-up cover opens in 3D" : "Front cover opens in 3D"
    end

    # The tags along the bottom of the cover, stacked when there are several.
    def cover_tags
      [ ("Expansion" if title.expansion?), ("Small box" if @show_box_format && title.small_box?) ].compact
    end

    def byline
      [ title.publishers.first, title.release_year ].compact_blank.join(" · ")
    end
end
