# One shelf of the title index: the titles released in a year, standing on a bronze plank under a plaque naming the year.
# Titles with no known year share a final "Undated" shelf. Each title whose box cover opens
# is marked with a small badge on its cover. Shelves hold one box format (BoxFormatTabsComponent),
# so their covers skip the "Small box" tag.
class TitleShelfComponent < ApplicationComponent
  # hidden_title_ids are the titles to tag as hidden from visitors, for superadmins.
  def initialize(year:, titles:, hidden_title_ids: [])
    @year = year
    @titles = titles
    @hidden_title_ids = hidden_title_ids
  end

  def render?
    @titles.any?
  end

  def call
    tag.section class: "title-shelf", aria: { labelledby: heading_id } do
      safe_join([
        tag.h2(tag.span(label, class: "title-shelf__plaque"), id: heading_id, class: "title-shelf__label"),
        tag.div(class: "title-grid title-shelf__titles") do
          safe_join(@titles.map { |title| render TitleCardComponent.new(title: title, show_flip_cover: true, show_box_format: false, hidden: title.id.in?(@hidden_title_ids)) })
        end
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
