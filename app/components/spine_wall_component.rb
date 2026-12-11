# Every title's left side photo, shrunk down and stood side by side on bronze planks like
# boxes on a shelf seen edge on. Each spine links to its title, and boxes that have been
# measured stand at their real height relative to the others.
# Load the titles with_attached_left_image to keep the photos to one query.
class SpineWallComponent < ApplicationComponent
  # Spines are drawn from the 320px :thumb variant, so this is the tallest a spine's image is.
  THUMB_EDGE = Title::BoxFaces::VARIANTS.dig(:thumb, :resize_to_limit, 0)
  TYPICAL_HEIGHT_MM = Title::BoxFaces::DEFAULT_DIMENSIONS[:height]

  # hidden_title_ids are the titles to tag as hidden from visitors, for superadmins.
  def initialize(titles:, hidden_title_ids: [])
    @titles = titles
    @hidden_title_ids = hidden_title_ids
  end

  def call
    if @titles.any?
      tag.ol(class: "spine-wall", aria: { label: "Box spines" }) { safe_join(@titles.map { |title| spine(title) }) }
    else
      tag.p("No left side photos yet.", class: "empty")
    end
  end

  private
    def spine(title)
      hidden = title.id.in?(@hidden_title_ids)
      tag.li(class: class_names("spine-wall__spine", "spine-wall__spine--hidden" => hidden), style: "--spine-scale: #{scale(title)}") do
        link_to title, class: "spine-wall__link", title: [ title.name, (hidden ? "hidden from visitors" : nil) ].compact.join(", ") do
          image_tag title.left_image.variant(:thumb), alt: title.name, loading: "lazy", decoding: "async",
            class: "spine-wall__image", **image_size(title.left_image)
        end
      end
    end

    # A measured box stands at its real height next to a typical big box; the rest stand at the typical height.
    def scale(title)
      return 1 unless title.box_height_mm

      (title.box_height_mm.to_f / TYPICAL_HEIGHT_MM).clamp(0.6, 1.3).round(3)
    end

    # The thumb's size, so each spine holds its place on the wall before its photo loads.
    def image_size(image)
      width, height = image.blob.metadata.values_at("width", "height").map(&:to_i)
      return {} unless width.positive? && height.positive?

      ratio = THUMB_EDGE.to_f / [ width, height ].max
      { width: (width * [ ratio, 1 ].min).round, height: (height * [ ratio, 1 ].min).round }
    end
end
