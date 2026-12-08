# Builds the History Time archive from the Karwansaray Publishers shop: one publication for each
# magazine below, and an issue for every numbered issue the shop lists, with its cover photo.
#
# Running it again picks up new issues and changed descriptions, and only downloads a cover when
# the shop's cover photo has changed. Issues the shop no longer lists are kept.
class HistoryTime::ShopImport
  PUBLISHER = "Karwansaray Publishers"

  # issue_zero names the shop product (by its handle) that is the magazine's issue 0, which the
  # shop lists as a free sample rather than by number.
  PUBLICATIONS = [
    { name: "Ancient History", slug: "ancient-history", shop_product_type: "Ancient History single issue", collection: "ancient-history-paper-back-issues", issue_zero: "ahm-issue-o" },
    { name: "Ancient Warfare", slug: "ancient-warfare", shop_product_type: "Ancient Warfare single issue", collection: "ancient-warfare-paper-back-issues" },
    { name: "Medieval Warfare", slug: "medieval-warfare", shop_product_type: "Medieval Warfare single issue", collection: "medieval-warfare-back-issues" },
    { name: "Medieval World", slug: "medieval-world", shop_product_type: "Medieval World single issue", collection: "medieval-world-paper-back-issues" }
  ].freeze

  COVER_EXTENSIONS = { "image/jpeg" => ".jpg", "image/png" => ".png", "image/webp" => ".webp", "image/gif" => ".gif" }.freeze

  def initialize(shop: HistoryTime::Shop.new, covers: true)
    @shop = shop
    @covers = covers
  end

  # Yields each product it looked at as (result, issue or product title), where result is
  # :added, :updated, :unchanged, :skipped (not a numbered issue) or :failed.
  def run
    publications = ensure_publications.index_by(&:shop_product_type)

    @shop.each_product do |product|
      publication = publications[product["product_type"]] or next
      shop_product = HistoryTime::ShopProduct.new(product, publication:, issue_zero: product["handle"] == issue_zero_handles[product["product_type"]])
      next yield(:skipped, shop_product.title) unless shop_product.issue?

      yield(*import(publication, shop_product))
    end
  end

  private
    def issue_zero_handles
      @issue_zero_handles ||= PUBLICATIONS.to_h { |details| [ details[:shop_product_type], details[:issue_zero] ] }.compact
    end

    def ensure_publications
      PUBLICATIONS.each_with_index.map do |details, position|
        HistoryTime::Publication.find_or_initialize_by(slug: details[:slug]).tap do |publication|
          publication.update!(name: details[:name], publisher: PUBLISHER, shop_product_type: details[:shop_product_type],
            shop_url: "#{HistoryTime::Shop::BASE_URL}/collections/#{details[:collection]}", position:)
        end
      end
    end

    def import(publication, shop_product)
      attributes = shop_product.attributes
      issue = publication.issues.find_by(shop_product_id: attributes[:shop_product_id]) || publication.issues.find_or_initialize_by(slug: attributes[:slug])
      issue.assign_attributes(attributes)
      result = issue.new_record? ? :added : (issue.changed? ? :updated : :unchanged)
      issue.save!

      result = :updated if attach_cover(issue) && result == :unchanged
      [ result, issue ]
    rescue ActiveRecord::RecordInvalid, HistoryTime::Shop::Error => error
      [ :failed, "#{shop_product.title}: #{error.message}" ]
    end

    def attach_cover(issue)
      return false unless @covers && issue.cover_url.present? && (issue.saved_change_to_cover_url? || !issue.cover.attached?)

      io, content_type = @shop.download(issue.cover_url)
      raise HistoryTime::Shop::Error, "the cover isn't an image (#{content_type})" unless content_type.to_s.start_with?("image/")

      extension = COVER_EXTENSIONS.fetch(content_type, "")
      issue.cover.attach(io:, filename: "#{issue.publication.slug}-#{issue.slug}#{extension}", content_type:)
      true
    end
end
