# Calls Scrappa's API (https://scrappa.co/docs), which reads public price pages so the archive
# doesn't have to. Every successful call spends one credit, so answers are cached for a day.
module PriceGuide::Scrappa
  BASE_URL = "https://scrappa.co/api"
  CACHE_TTL = 1.day

  class << self
    def available?
      api_key.present?
    end

    # The "data" part of Scrappa's answer to GET +path+.
    def get(path, params)
      raise PriceGuide::Error, "Scrappa has no API key set" unless available?

      Rails.cache.fetch([ "price_guide", "scrappa", path, params.sort ], expires_in: CACHE_TTL) do
        response = connection.get("#{BASE_URL}#{path}", params:, headers: { "X-API-KEY" => api_key })
        raise PriceGuide::Error, "Scrappa couldn't answer #{path}: #{response["message"] || response["error"]}" if response["success"] == false

        response.fetch("data")
      end
    rescue GameMetadata::Error => error
      raise PriceGuide::Error, error.message
    end

    private
      def api_key
        Rails.application.credentials.dig(:scrappa, :key).presence || ENV["SCRAPPA_API_KEY"].presence
      end

      # Scrappa fetches the page live, which can take several seconds.
      def connection
        GameMetadata::Connection.new(open_timeout: 5, read_timeout: 30)
      end
  end
end
