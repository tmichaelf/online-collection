class TitleCardComponent < ApplicationComponent
  with_collection_parameter :title

  # Expansions carry an "Expansion" tag on their cover, on every shelf.
  # show_flip_cover marks titles whose box cover opens in the 3D viewer. Load the titles
  # with_cover_face_attachments to keep that to one query per kind of cover photo.
  def initialize(title:, condition: nil, show_flip_cover: false)
    @title = title
    @condition = condition
    @show_flip_cover = show_flip_cover
  end

  private
    attr_reader :title, :condition

    def flip_cover
      title.flip_cover if @show_flip_cover
    end

    def flip_cover_label
      flip_cover == :up ? "Flip-up cover opens in 3D" : "Front cover opens in 3D"
    end

    def byline
      [ title.publisher, title.release_year ].compact_blank.join(" · ")
    end
end
