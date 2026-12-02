require "net/http"

# A polite client for the Karwansaray Publishers shop, a Shopify store whose public products.json
# lists every product with its description and images. It checks each site's robots.txt before
# fetching from it, identifies itself, and waits between requests so the import never hammers
# the shop or its image CDN.
class HistoryTime::Shop
  class Error < StandardError; end
  class Disallowed < Error; end

  BASE_URL = "https://www.karwansaraypublishers.com"
  PAGE_SIZE = 250
  NETWORK_ERRORS = [ Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, IOError, Net::ProtocolError ].freeze

  def self.user_agent
    ENV.fetch("HISTORY_TIME_USER_AGENT", "BigBoxArchive/1.0 (personal magazine catalogue; Rails #{Rails.version})")
  end

  # delay is the pause between any two requests, in seconds.
  def initialize(base_url: BASE_URL, delay: ENV.fetch("HISTORY_TIME_DELAY", 1).to_f, user_agent: self.class.user_agent)
    @base_url = base_url
    @delay = delay
    @user_agent = user_agent
    @robots = {}
    @last_request_at = nil
  end

  # Every product in the shop, a page at a time.
  def each_product
    return enum_for(:each_product) unless block_given?

    (1..).each do |page|
      products = JSON.parse(get("#{@base_url}/products.json?limit=#{PAGE_SIZE}&page=#{page}").body).fetch("products")
      break if products.empty?

      products.each { |product| yield product }
    end
  rescue JSON::ParserError, KeyError => error
    raise Error, "The shop's product list wasn't readable: #{error.message}"
  end

  # Downloads an image, such as an issue's cover, as [ StringIO, content type ].
  def download(url)
    response = get(url, redirects: 3)
    [ StringIO.new(response.body), response.content_type ]
  end

  private
    def get(url, redirects: 0)
      uri = URI(url)
      raise Disallowed, "#{uri.host}'s robots.txt doesn't allow fetching #{uri.request_uri}" unless robots_for(uri).allowed?(uri.request_uri)

      response = request(uri)
      case response
      when Net::HTTPSuccess then response
      when Net::HTTPRedirection
        raise Error, "#{url} redirected too many times" unless redirects.positive?

        get(URI.join(url, response["location"]).to_s, redirects: redirects - 1)
      else raise Error, "#{uri.host} answered #{response.code} for #{uri.request_uri}"
      end
    end

    def robots_for(uri)
      @robots[uri.host] ||= begin
        response = request(URI("#{uri.scheme}://#{uri.host}/robots.txt"))
        response.is_a?(Net::HTTPSuccess) ? HistoryTime::Robots.new(response.body, user_agent_token: "BigBoxArchive") : HistoryTime::Robots.allow_all
      end
    end

    def request(uri)
      wait_for_turn
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 30) do |http|
        http.request(Net::HTTP::Get.new(uri, "User-Agent" => @user_agent))
      end
    rescue *NETWORK_ERRORS => error
      raise Error, "#{uri.host}: #{error.class}: #{error.message}"
    end

    def wait_for_turn
      if @last_request_at && (wait = @delay - (monotonic_now - @last_request_at)).positive?
        sleep wait
      end
      @last_request_at = monotonic_now
    end

    def monotonic_now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
end
