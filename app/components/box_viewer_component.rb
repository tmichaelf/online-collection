# An interactive 3D model of a title's box, built from its six photos.
# When the inside of the front cover has been photographed, the cover opens: like a book
# for most boxes, or lifting upwards once both photos of a flip-up cover are in.
# Falls back to the front photo where JavaScript or WebGL isn't available.
class BoxViewerComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def render?
    @title.front_image.attached?
  end

  private
    attr_reader :title

    # Quick-loading textures for the first view.
    def textures
      face_urls(:display)
    end

    # Sharper textures swapped in once someone zooms in or goes full screen.
    def detail_textures
      face_urls(:detail)
    end

    def face_urls(variant)
      title.viewer_faces.index_with { |face| helpers.url_for(title.face_image(face).variant(variant)) }
    end

    def dimensions
      title.box_dimensions
    end

    # "side", "up" or "" when the cover doesn't open.
    def flip_cover
      title.flip_cover.to_s
    end

    def flip_cover?
      title.flip_cover?
    end

    def flip_up?
      title.flip_cover == :up
    end

    def cover_button_title
      if flip_up?
        "Lift the front cover to see inside (O)"
      else
        "Open the front cover like a book to see inside (O)"
      end
    end

    def views
      %w[ front back left right top bottom ].map { |face| [ face, Title.face_label(face) ] }
    end
end
