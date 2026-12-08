# The titles on the collector's wantlist, with what a complete boxed copy sells for, to shop with.
class CollectionExport::Wantlist < CollectionExport
  def headers
    [ "Title", "Record", "Edition", "Platform", "Release year", "Publisher", "Wanted since",
      "Complete in box low (USD)", "Complete in box high (USD)" ]
  end

  def records
    user.wants.by_title_name.order(:id).includes(title: :prices)
  end

  def row(want)
    title = want.title
    value = title.price_range("complete")

    [ title.name, title.record_number, title.edition, title.platform, title.release_year, title.publisher, want.created_at,
      dollars(value&.min), dollars(value&.max) ]
  end
end
