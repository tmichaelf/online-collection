# Looks up big box games in public game databases so the admin title form can fill itself in.
#
# IGDB is searched first when its keys are set (see GameMetadata::Igdb), and Wikidata, which
# needs no keys, is the fallback. Lookups that fail never stop a title being typed in by hand.
module GameMetadata
  class Error < StandardError; end
  class NotFound < Error; end

  CACHE_TTL = 12.hours

  class << self
    def sources
      [ Igdb, Wikidata ].select(&:available?)
    end

    # Matches for +query+ from the first source that has any. Raises Error only when every source failed.
    def search(query)
      query = query.to_s.squish
      return [] if query.length < 2

      failures = sources.filter_map do |source|
        matches = cached(source, :search, query.downcase) { source.search(query) }
        return matches if matches.any?
        nil
      rescue Error => error
        Rails.logger.warn("[GameMetadata] #{source.name} search failed: #{error.message}")
        error
      end

      failures.size == sources.size ? raise(failures.last) : []
    end

    # Full details for a match id such as "igdb-1234" or "wikidata-Q1023316".
    def find(id)
      key, source_id = id.to_s.split("-", 2)
      source = sources.find { |candidate| candidate.key == key }
      raise NotFound, "Unknown game #{id.inspect}" if source.nil? || source_id.blank?

      cached(source, :find, source_id) { source.find(source_id) }
    end

    private
      def cached(source, *key, &)
        Rails.cache.fetch([ "game_metadata", source.key, *key ], expires_in: CACHE_TTL, &)
      end
  end
end
