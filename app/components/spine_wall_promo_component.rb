# The Titles page's call to the spine wall: a wide bronze-trimmed panel with a strip of real
# box spines standing on a plank, a heading and a button. The whole panel is one link.
# Renders nothing until some title has a left side photo.
class SpineWallPromoComponent < ApplicationComponent
  # titles are the spines to stand in the strip, loaded with_attached_left_image; count is how many the wall holds.
  def initialize(titles:, count:)
    @titles = titles
    @count = count
  end

  def render?
    @count.positive?
  end

  def call
    link_to helpers.titles_spines_path, class: "spine-promo", aria: { label: "Browse the spine wall: #{spine_count}" } do
      safe_join([ text, strip ])
    end
  end

  private
    def text
      tag.div(class: "spine-promo__text") do
        safe_join([
          tag.p("Every box, edge on", class: "eyebrow spine-promo__eyebrow"),
          tag.h2("The spine wall", class: "spine-promo__heading"),
          tag.p("See the whole archive the way it stands on a real shelf: #{spine_count} side by side.", class: "spine-promo__lede"),
          tag.span(class: "button spine-promo__button") { safe_join([ "Browse the spine wall", tag.span("→", class: "spine-promo__arrow", aria: { hidden: true }) ], " ") }
        ])
      end
    end

    def strip
      tag.div(class: "spine-promo__strip", aria: { hidden: true }) do
        safe_join(@titles.map { |title| image_tag(title.left_image.variant(:thumb), alt: "", loading: "lazy", decoding: "async", class: "spine-promo__spine") })
      end
    end

    def spine_count
      helpers.pluralize(@count, "spine")
    end
end
