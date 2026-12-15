# Full-text search, filters and sorting for the public archive.
module Title::Searchable
  extend ActiveSupport::Concern

  SORTS = {
    "name" => "Name",
    "newest" => "Newest release",
    "oldest" => "Oldest release",
    "recent" => "Recently added"
  }.freeze

  included do
    # Matches every word in the query, treating each as a prefix ("ultim vii" finds "Ultima VII").
    scope :matching, ->(query) {
      terms = query.to_s.downcase.scan(/[[:alnum:]]+/).first(10)
      next all if terms.empty?

      tsquery = sanitize_sql_array([ "to_tsquery('simple', ?)", terms.map { |term| "#{term}:*" }.join(" & ") ])
      where("titles.searchable @@ #{tsquery}").reorder(Arel.sql("ts_rank(titles.searchable, #{tsquery}) DESC, titles.name"))
    }

    # Titles whose name holds every word typed, in any order ("sim 2000" finds "SimCity 2000"), for the
    # admin dashboard's title search. Names that start with what was typed come first.
    scope :named_like, ->(query) {
      query = query.to_s.squish
      terms = query.split.first(10)
      next none if terms.empty?

      terms.reduce(all) { |titles, term| titles.where("titles.name ILIKE ?", "%#{sanitize_sql_like(term)}%") }
        .reorder(Arel.sql(sanitize_sql_array([ "titles.name ILIKE ? DESC", "#{sanitize_sql_like(query)}%" ])), :name)
    }

    scope :boxed_as, ->(box_format) { box_format.to_s.in?(box_formats.keys) ? where(box_format: box_format) : all }
    scope :published_by, ->(publisher) { publisher.present? ? crediting(:publisher, publisher) : all }
    scope :in_genre, ->(genre) { genre.present? ? where(genre: genre) : all }
    scope :on_platform, ->(platform) { platform.present? ? where(platform: platform) : all }
    scope :released_in_decade, ->(decade) {
      decade.to_s.match?(/\A\d{4}\z/) ? where(release_year: decade.to_i...(decade.to_i + 10)) : all
    }

    scope :sorted_by, ->(sort) {
      case sort
      when "newest" then reorder(release_year: :desc, name: :asc)
      when "oldest" then reorder(release_year: :asc, name: :asc)
      when "recent" then reorder(created_at: :desc)
      when "name" then reorder(:name)
      else all
      end
    }

    # Groups the results into year shelves for the title index: oldest year first (newest first when
    # sorting by newest release), titles with no year last, keeping the current order within each year.
    scope :shelved_by_year, ->(newest_first: false) {
      reorder(Arel.sql("titles.release_year #{newest_first ? "DESC" : "ASC"} NULLS LAST"), *order_values)
    }
  end

  class_methods do
    def search(query: nil, box_format: nil, publisher: nil, genre: nil, platform: nil, decade: nil, sort: nil)
      titles = alphabetical
        .matching(query)
        .boxed_as(box_format)
        .published_by(publisher)
        .in_genre(genre)
        .on_platform(platform)
        .released_in_decade(decade)

      sort.present? || query.blank? ? titles.sorted_by(sort.presence || "name") : titles
    end

    def filter_options
      {
        publishers: where.not(publisher: [ nil, "" ]).distinct.pluck(:publisher).flat_map { |text| company_names(text) }.uniq.sort_by(&:downcase),
        genres: distinct_values(:genre),
        platforms: distinct_values(:platform),
        decades: where.not(release_year: nil).distinct.pluck(Arel.sql("(release_year / 10) * 10")).sort
      }
    end

    # How many titles there are of each box format, as { "big_box" => 120, "small_box" => 4 }.
    def box_format_counts
      box_formats.keys.index_with(0).merge(unscope(:order).group(:box_format).count)
    end

    private
      def distinct_values(column)
        where.not(column => [ nil, "" ]).distinct.order(column).pluck(column)
      end
  end
end
