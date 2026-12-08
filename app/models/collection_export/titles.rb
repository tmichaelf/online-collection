# The collector's big box games: one row per copy they own, with the title's details, what
# shape their copy is in, their notes and what a copy in that shape sells for (Title::Prices).
class CollectionExport::Titles < CollectionExport
  # Price guides value a loose copy (disks and manual without the box) rather than an incomplete one.
  PRICE_CONDITIONS = { "incomplete" => "loose" }.freeze

  def headers
    [ "Title", "Record", "Edition", "Platform", "Release year", "Publisher", "Developer", "Genre", "Series",
      "Expansion for", "Product code", "Condition", "Acquired on", "Added on",
      "Market value low (USD)", "Market value high (USD)", "Notes" ]
  end

  def records
    user.collection_items.by_title_name.order(:id).includes(:rich_text_notes, title: %i[ base_title prices ])
  end

  def row(item)
    title = item.title
    value = title.price_range(PRICE_CONDITIONS.fetch(item.condition, item.condition))

    [ title.name, title.record_number, title.edition, title.platform, title.release_year, title.publisher, title.developer,
      title.genre, title.series, title.base_title&.name, title.product_code,
      ConditionBadgeComponent::LABELS.fetch(item.condition, item.condition.humanize), item.acquired_on, item.created_at,
      dollars(value&.min), dollars(value&.max), plain_text(item.notes) ]
  end
end
