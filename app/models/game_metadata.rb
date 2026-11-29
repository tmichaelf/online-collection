# Looks up big box games in public game databases so the admin title form can fill itself in.
#
# IGDB is searched first when its keys are set (see GameMetadata::Igdb), and Wikidata, which
# needs no keys, adds any games IGDB doesn't list. Lookups that fail never stop a title being typed in by hand.
module GameMetadata
  class Error < StandardError; end
  class NotFound < Error; end

  CACHE_TTL = 12.hours
  MAX_MATCHES = 15
  ENOUGH_MATCHES = 5

  class << self
    def sources
      [ Igdb, Wikidata ].select(&:available?)
    end

    # Matches for +query+ from every source, best first: IGDB's, then any Wikidata adds. Each source
    # is searched for the name as typed, then for its core name (see SearchTerms) when that finds
    # few, so compilations and oddly named boxes still turn up their games. Raises Error only when
    # every source failed.
    def search(query)
      terms = SearchTerms.for(query)
      return [] if terms.first.to_s.length < 2

      failures = []
      matches = sources.flat_map do |source|
        search_source(source, terms)
      rescue Error => error
        Rails.logger.warn("[GameMetadata] #{source.name} search failed: #{error.message}")
        failures << error
        []
      end

      raise failures.last if failures.any? && failures.size == sources.size
      distinct(matches).first(MAX_MATCHES)
    end

    # Full details for a match id such as "igdb-1234" or "wikidata-Q1023316".
    def find(id)
      key, source_id = id.to_s.split("-", 2)
      source = sources.find { |candidate| candidate.key == key }
      raise NotFound, "Unknown game #{id.inspect}" if source.nil? || source_id.blank?

      cached(source, :find, source_id) { source.find(source_id) }
    end

    private
      def search_source(source, terms)
        terms.each_with_object([]) do |term, matches|
          break matches if matches.size >= ENOUGH_MATCHES
          matches.concat cached(source, :search, term.downcase) { source.search(term) }
        end
      end

      # One match per game: the same id, or the same name and year from a later source, is dropped.
      def distinct(matches)
        matches.uniq(&:id).uniq { |game| [ game.name.downcase.gsub(/[^[:alnum:]]/, ""), game.release_year ] }
      end

      def cached(source, *key, &)
        Rails.cache.fetch([ "game_metadata", source.key, *key ], expires_in: CACHE_TTL, &)
      end
  end
end
