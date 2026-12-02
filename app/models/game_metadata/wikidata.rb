# Wikidata needs no account or keys, so it is always available. Its game entries are thinner
# than IGDB's, but usually name the publisher, developer, release date, platforms and genre,
# and the English Wikipedia article supplies a description.
module GameMetadata::Wikidata
  API_URL = "https://www.wikidata.org/w/api.php"
  WIKIPEDIA_SUMMARY_URL = "https://en.wikipedia.org/api/rest_v1/page/summary"

  INSTANCE_OF, PUBLICATION_DATE, PUBLISHER, DEVELOPER, PLATFORM, GENRE, SERIES, IGDB_ID = %w[ P31 P577 P123 P178 P400 P136 P179 P5794 ]
  GAME_MODE, ENGINE, DESIGNER, COMPOSER, STEAM_APP_ID = %w[ P404 P408 P287 P86 P1733 ]
  LINKED_PROPERTIES = [ PUBLISHER, DEVELOPER, PLATFORM, GENRE, SERIES, GAME_MODE, ENGINE, DESIGNER, COMPOSER ].freeze
  DAY_PRECISION = 11

  # Video game, expansion pack, free or open-source video game, and video game compilation.
  GAME_CLASSES = %w[ Q7889 Q209163 Q21125433 Q16070115 ].freeze
  GAME_DESCRIPTION = /\b(video|computer) games?\b|expansion pack|game compilation/i

  class << self
    def key = "wikidata"
    def label = "Wikidata"
    def available? = true

    # Label and alias matches (which also catch a name still being typed) come first, then
    # games whose label merely contains every word, such as "Scholastic's The Magic School Bus:
    # Space Exploration Game" for "Magic School Bus".
    def search(query)
      labelled = api(action: "wbsearchentities", search: query, language: "en", uselang: "en", type: "item", limit: 20).fetch("search", [])
      ids = (labelled.map { |match| match["id"] } + full_text_search(query)).uniq
      return [] if ids.empty?

      entities = entities(ids.first(50), props: "claims|labels|descriptions")
      descriptions = labelled.to_h { |match| [ match["id"], match["description"] ] }

      ids.filter_map do |id|
        entity = entities[id]
        description = descriptions[id] || entity&.dig("descriptions", "en", "value")
        next unless entity && game?(entity, description)

        name = labelled.find { |match| match["id"] == id }&.dig("label") || label_of(entity)
        next if name.blank?

        GameMetadata::Game.new(id: "#{key}-#{id}", source: label, name:, release_year: release_year(entity), hint: description&.upcase_first)
      end.first(10)
    end

    def find(qid)
      raise GameMetadata::NotFound, "Not a Wikidata id: #{qid.inspect}" unless qid.to_s.match?(/\AQ\d+\z/)

      entity = entities([ qid ], props: "claims|labels|aliases|descriptions|sitelinks", sitefilter: "enwiki")[qid]
      raise GameMetadata::NotFound, "Wikidata has no item #{qid}" if entity.nil? || entity.key?("missing")

      article = entity.dig("sitelinks", "enwiki", "title")
      wikipedia_url = "https://en.wikipedia.org/wiki/#{ERB::Util.url_encode(article.tr(" ", "_"))}" if article
      labels = labels_for(entity)

      GameMetadata::Game.new(
        id: "#{key}-#{qid}", source: label, name: label_of(entity), release_year: release_year(entity),
        publisher: labels.values_at(*values(entity, PUBLISHER)).compact.first,
        developer: labels.values_at(*values(entity, DEVELOPER)).compact.first,
        genre: labels.values_at(*values(entity, GENRE)).compact.first&.sub(/ (video )?game\z/, "")&.upcase_first,
        platform: GameMetadata::Platforms.pick(labels.values_at(*values(entity, PLATFORM))),
        description: (wikipedia_extract(article) if article) || entity.dig("descriptions", "en", "value")&.upcase_first,
        url: wikipedia_url || "https://www.wikidata.org/wiki/#{qid}",
        released_on: release_date(entity),
        series: labels.values_at(*values(entity, SERIES)).compact.first,
        alternative_names: entity.dig("aliases", "en").to_a.filter_map { |alias_name| alias_name["value"] },
        game_modes: labels.values_at(*values(entity, GAME_MODE)).compact.map { |mode| mode.sub(/ (video )?game\z/, "").upcase_first },
        engine: labels.values_at(*values(entity, ENGINE)).compact.first,
        designers: labels.values_at(*values(entity, DESIGNER)).compact,
        composers: labels.values_at(*values(entity, COMPOSER)).compact,
        wikidata_id: qid,
        wikipedia_url: wikipedia_url,
        igdb_url: strings(entity, IGDB_ID).first&.then { |slug| "https://www.igdb.com/games/#{ERB::Util.url_encode(slug)}" },
        steam_app_id: strings(entity, STEAM_APP_ID).grep(/\A\d+\z/).first&.to_i
      )
    end

    private
      # Items that are games and contain every word of +query+, via the site's full-text search.
      def full_text_search(query)
        words = query.gsub(/[^[:alnum:]'’ ]/, " ").squish
        return [] if words.blank?

        classes = GAME_CLASSES.map { |game_class| "#{INSTANCE_OF}=#{game_class}" }.join("|")
        api(action: "query", list: "search", srsearch: "#{words} haswbstatement:#{classes}", srnamespace: 0, srlimit: 20, srprop: "")
          .dig("query", "search").to_a.filter_map { |match| match["title"] if match["title"].to_s.match?(/\AQ\d+\z/) }
      end

      def api(**params)
        connection.get API_URL, params: { format: "json", **params }
      end

      def entities(ids, **params)
        return {} if ids.empty?
        api(action: "wbgetentities", ids: ids.uniq.join("|"), languages: "en", **params).fetch("entities", {})
      end

      def connection
        GameMetadata::Connection.new
      end

      def game?(entity, description)
        (values(entity, INSTANCE_OF) & GAME_CLASSES).any? || description.to_s.match?(GAME_DESCRIPTION)
      end

      # Ids of the items a property points at, best ranked first.
      def values(entity, property)
        ranked_values(entity, property).filter_map { |value| value["id"] if value.is_a?(Hash) }
      end

      # Plain string values of a property, such as external ids, best ranked first.
      def strings(entity, property)
        ranked_values(entity, property).grep(String)
      end

      def ranked_values(entity, property)
        entity.dig("claims", property).to_a
          .reject { |claim| claim["rank"] == "deprecated" }
          .sort_by { |claim| claim["rank"] == "preferred" ? 0 : 1 }
          .filter_map { |claim| claim.dig("mainsnak", "datavalue", "value") }
      end

      def label_of(entity)
        entity.dig("labels", "en", "value")
      end

      # English labels for the linked items (publisher, developer, platforms and so on), in one request.
      # wbgetentities takes at most 50 ids.
      def labels_for(entity)
        ids = LINKED_PROPERTIES.flat_map { |property| values(entity, property).first(5) }.uniq.first(50)
        entities(ids, props: "labels").transform_values { |linked| label_of(linked) }
      end

      def release_year(entity)
        entity.dig("claims", PUBLICATION_DATE).to_a
          .filter_map { |claim| claim.dig("mainsnak", "datavalue", "value", "time")&.then { |time| time[/\A[+-]?(\d{4})/, 1]&.to_i } }
          .min
      end

      # The earliest release known to the day; dates only known to the month or year are left to release_year.
      def release_date(entity)
        entity.dig("claims", PUBLICATION_DATE).to_a
          .filter_map { |claim| claim.dig("mainsnak", "datavalue", "value") }
          .select { |value| value["precision"].to_i >= DAY_PRECISION }
          .filter_map { |value| value["time"].to_s.match(/\A\+?(\d{4})-(\d{2})-(\d{2})/)&.captures&.map(&:to_i) }
          .select { |parts| Date.valid_date?(*parts) }
          .map { |parts| Date.new(*parts) }
          .min
      end

      def wikipedia_extract(article)
        connection.get("#{WIKIPEDIA_SUMMARY_URL}/#{ERB::Util.url_encode(article.tr(" ", "_"))}")["extract"].presence
      rescue GameMetadata::Error
        nil
      end
  end
end
