# Reads one product from the shop's products.json as an issue of a publication: its number from
# the product title ("Ancient Warfare XVII.6", "Ancient History Magazine 62 (pre-order)"), and the
# summary, theme and article lists from the product description.
#
# Products of the publication's type that aren't numbered issues, such as a sample issue or a
# bundle of every issue, aren't issues? and are left out of the archive. The exception is a free
# sample that is really the magazine's issue 0 (issue_zero: true), such as Ancient History's.
class HistoryTime::ShopProduct
  def initialize(product, publication:, issue_zero: false)
    @product = product
    @publication = publication
    @issue_zero = issue_zero
  end

  def issue?
    @issue_zero || title_match.present?
  end

  def attributes
    {
      name: name,
      number: HistoryTime::Issue.number_from(volume:, issue_number:),
      volume: volume,
      issue_number: issue_number,
      slug: HistoryTime::Issue.number_from(volume:, issue_number:).parameterize,
      theme: description.theme,
      summary: description.summary,
      theme_articles: description.theme_articles,
      feature_articles: description.feature_articles,
      upcoming: !@issue_zero && title_match[:upcoming].present?,
      listed_at: @product["published_at"],
      shop_product_id: @product.fetch("id"),
      shop_url: "#{HistoryTime::Shop::BASE_URL}/products/#{@product.fetch("handle")}",
      cover_url: @product["images"]&.first&.dig("src")
    }
  end

  def title
    @product["title"]
  end

  private
    def title_match
      @title_match ||= title.to_s.squish.match(
        /\A#{Regexp.escape(@publication.name)}(?: magazine)? (?:(?<volume>[IVXLC]+)\.(?<issue>\d+)|(?<plain>\d+))(?<upcoming> \(pre-?order\))?\z/i
      )
    end

    def name
      "#{@publication.name} #{HistoryTime::Issue.number_from(volume:, issue_number:)}"
    end

    def volume
      HistoryTime::RomanNumeral.parse(title_match[:volume]) if !@issue_zero && title_match[:volume]
    end

    def issue_number
      @issue_zero ? 0 : (title_match[:issue] || title_match[:plain]).to_i
    end

    def description
      @description ||= Description.new(@product["body_html"])
    end

    # The product description: a sentence or two about the issue, then "Theme: ..." over a list
    # of the theme's articles, then "Features:" over a list of the other articles.
    class Description
      attr_reader :theme_articles, :feature_articles

      def initialize(html)
        @fragment = Nokogiri::HTML5.fragment(html.to_s)
        @theme_articles = []
        @feature_articles = []
        read_article_lists
      end

      # Leaves out the shop's notes to buyers ("Note: you can add this to your cart...").
      def summary
        nodes = @fragment.children.take_while { |node| node.xpath("self::ul | self::ol | .//strong | .//ul | .//ol").empty? }
        nodes.map { |node| node.text.squish }.reject { |text| text.match?(/\Anote\b/i) }.join(" ").squish.presence
      end

      def theme
        heading = theme_heading or return
        heading.parent.text.squish.sub(/\Atheme\s*:?\s*/i, "").presence
      end

      private
        def theme_heading
          @fragment.xpath(".//strong").find { |strong| strong.text.squish.match?(/\Atheme\b/i) }
        end

        # Each list item belongs to whichever heading came before it.
        def read_article_lists
          list = @feature_articles
          @fragment.xpath(".//strong | .//li").each do |node|
            if node.name == "strong"
              list = node.text.squish.match?(/\Atheme\b/i) ? @theme_articles : @feature_articles
            elsif (text = node.text.squish).present?
              list << text
            end
          end
        end
    end
end
