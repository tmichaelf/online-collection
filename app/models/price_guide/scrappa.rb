# Calls Scrappa's API (https://scrappa.co/docs), which reads public price pages so the archive
# doesn't have to. Every successful call spends one credit, so answers are cached for a day.
module PriceGuide::Scrappa
  BASE_URL = "https://scrappa.co/api"
  CACHE_TTL = 1.day
  # Scrappa marks some failures retryable (such as PARSER_DRIFT, when it couldn't read
  # PriceCharting's page); those are tried once more after this many seconds. Failures cost no credit.
  mattr_accessor :retry_delay, default: 1.0

  class << self
    def available?
      api_key.present?
    end

    # The "data" part of Scrappa's answer to GET +path+.
    def get(path, params)
      raise PriceGuide::Error, "Scrappa has no API key set" unless available?

      Rails.cache.fetch([ "price_guide", "scrappa", path, params.sort ], expires_in: CACHE_TTL) do
        response = fetch(path, params)
        raise PriceGuide::Error, "Scrappa couldn't answer #{path}: #{explain(response) || "no reason given"}" if response["success"] == false

        response.fetch("data")
      end
    end

    private
      def fetch(path, params, retried: false)
        connection.get("#{BASE_URL}#{path}", params:, headers: { "X-API-KEY" => api_key })
      rescue GameMetadata::Connection::Unauthorized
        raise PriceGuide::Unauthorized, "Scrappa refused the API key"
      rescue GameMetadata::Connection::HTTPError => error
        body = JSON.parse(error.body) rescue {}
        body = {} unless body.is_a?(Hash)
        if retryable?(body) && !retried
          sleep retry_delay if retry_delay.positive?
          return fetch(path, params, retried: true)
        end

        reason = explain(body)
        raise PriceGuide::Error, reason ? "Scrappa couldn't answer #{path} (#{error.status}): #{reason}" : "Scrappa couldn't answer #{path}: #{error.message}"
      rescue GameMetadata::Error => error
        raise PriceGuide::Error, "Scrappa couldn't answer #{path}: #{error.message}"
      end

      # Scrappa explains a failure as { "error": { "code", "message", "retryable" } }, or with
      # those keys at the top level.
      def error_details(body)
        details = body["error"].is_a?(Hash) ? body["error"] : body
        { code: details["code"].presence, message: (details["message"].presence || (body["error"] if body["error"].is_a?(String))).presence,
          retryable: details["retryable"] == true || body["retryable"] == true }
      end

      def retryable?(body) = error_details(body)[:retryable]

      # "The PriceCharting response could not be read. Please retry later. (PARSER_DRIFT)"
      def explain(body)
        details = error_details(body)
        [ details[:message], ("(#{details[:code]})" if details[:code]) ].compact.join(" ").presence
      end

      def api_key
        Rails.application.credentials.dig(:scrappa, :key).presence || ENV["SCRAPPA_API_KEY"].presence
      end

      # Scrappa fetches the page live, which can take several seconds.
      def connection
        GameMetadata::Connection.new(open_timeout: 5, read_timeout: 30)
      end
  end
end
