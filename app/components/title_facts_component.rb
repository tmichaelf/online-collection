# The catalogue entry beside the 3D viewer: who made the game, when, and which copy this is.
# Publisher, genre, platform and decade link to the archive filtered by that value.
class TitleFactsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def call
    render FactsComponent.new(facts, class_name: "title-facts")
  end

  private
    attr_reader :title

    def facts
      {
        "Publisher".pluralize(title.publishers.size.clamp(1, 2)) => publisher_links,
        "Developer".pluralize(title.developers.size.clamp(1, 2)) => title.developers.join(", ").presence,
        "Released" => released,
        "Series" => title.series,
        "Genre" => filter_link(title.genre, genre: title.genre),
        "Platform" => filter_link(title.platform, platform: title.platform),
        "Box" => box_format_link,
        "Edition" => title.edition,
        "Media" => title.media,
        "Product code" => (tag.code(title.product_code) if title.product_code.present?),
        "Critic score" => critic_score
      }
    end

    def critic_score
      return unless title.critic_score

      reviews = " from #{pluralize title.critic_review_count, 'review'}" if title.critic_review_count.to_i.positive?
      safe_join([ tag.strong(title.critic_score), " / 100", reviews.to_s ])
    end

    def released
      if title.released_on
        tag.time(l(title.released_on, format: :long), datetime: title.released_on.iso8601)
      elsif title.release_year
        filter_link(title.release_year, decade: title.release_year / 10 * 10)
      end
    end

    # Links to the shelves of the same box format; big boxes are the index's default.
    def box_format_link
      filter = title.small_box? ? { box_format: title.box_format } : {}
      link_to title.box_format_label, helpers.titles_path(filter), title: "More #{title.box_format_label.downcase.pluralize} in the archive"
    end

    # Each publisher links to the archive filtered by it.
    def publisher_links
      links = title.publishers.map { |publisher| filter_link(publisher, publisher:) }
      safe_join(links, ", ") if links.any?
    end

    def filter_link(text, **filter)
      link_to text, helpers.titles_path(filter), title: "More titles like this in the archive" if text.present?
    end
end
