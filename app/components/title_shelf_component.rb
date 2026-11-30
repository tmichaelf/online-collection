# One shelf of the title index: the titles released in a year, standing on a bronze plank under a plaque naming the year.
# Titles with no known year share a final "Undated" shelf. Each title whose box cover opens
# is marked with a small badge on its cover.
class TitleShelfComponent < ApplicationComponent
  def initialize(year:, titles:)
    @year = year
    @titles = titles
  end

  def render?
    @titles.any?
  end

  def call
    tag.section class: "title-shelf", aria: { labelledby: heading_id } do
      safe_join([
        tag.h2(tag.span(label, class: "title-shelf__plaque"), id: heading_id, class: "title-shelf__label"),
        tag.div(class: "title-grid title-shelf__titles") { render TitleCardComponent.with_collection(@titles, show_flip_cover: true) }
      ])
    end
  end

  private
    def label
      @year&.to_s || "Undated"
    end

    def heading_id
      "shelf-#{label.downcase}"
    end
end
