# The catalogue entry beside the 3D viewer: who made the game, when, and which copy this is.
# Publisher, genre, platform and decade link to the archive filtered by that value.
class TitleFactsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def call
    tag.dl class: "facts title-facts" do
      safe_join(facts.map { |label, value| safe_join([ tag.dt(label), tag.dd(value) ]) })
    end
  end

  private
    attr_reader :title

    def facts
      {
        "Publisher" => filter_link(title.publisher, publisher: title.publisher),
        "Developer" => title.developer,
        "Released" => released,
        "Series" => title.series,
        "Genre" => filter_link(title.genre, genre: title.genre),
        "Platform" => filter_link(title.platform, platform: title.platform),
        "Edition" => title.edition,
        "Media" => title.media,
        "Product code" => (tag.code(title.product_code) if title.product_code.present?)
      }.compact_blank
    end

    def released
      if title.released_on
        tag.time(l(title.released_on, format: :long), datetime: title.released_on.iso8601)
      elsif title.release_year
        filter_link(title.release_year, decade: title.release_year / 10 * 10)
      end
    end

    def filter_link(text, **filter)
      link_to text, helpers.titles_path(filter), title: "More titles like this in the archive" if text.present?
    end
end
