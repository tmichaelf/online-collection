require "net/http"

# A small JSON-over-HTTPS client with short timeouts, so a slow source can't hold up the form.
class GameMetadata::Connection
  class Unauthorized < GameMetadata::Error; end

  # Any other answer that isn't a success, with its status and body, for callers whose API
  # explains its errors in the body (Scrappa).
  class HTTPError < GameMetadata::Error
    attr_reader :status, :body

    def initialize(message, status:, body:)
      super(message)
      @status = status
      @body = body
    end
  end

  NETWORK_ERRORS = [ Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, IOError, Net::ProtocolError ].freeze

  def initialize(user_agent: self.class.user_agent, open_timeout: 3, read_timeout: 6)
    @user_agent = user_agent
    @open_timeout = open_timeout
    @read_timeout = read_timeout
  end

  # Wikimedia asks API clients for a User-Agent that says who they are; set GAME_METADATA_USER_AGENT
  # to something like "BigBoxArchive/1.0 (you@example.com)".
  def self.user_agent
    ENV.fetch("GAME_METADATA_USER_AGENT", "BigBoxArchive/1.0 (Rails #{Rails.version}; Net::HTTP)")
  end

  def get(url, params: {}, headers: {})
    uri = URI(url)
    uri.query = URI.encode_www_form(params) if params.any?
    perform uri, Net::HTTP::Get.new(uri, headers)
  end

  def post(url, body: nil, form: nil, headers: {})
    uri = URI(url)
    request = Net::HTTP::Post.new(uri, headers)
    form ? request.set_form_data(form) : request.body = body
    perform uri, request
  end

  private
    attr_reader :user_agent, :open_timeout, :read_timeout

    def perform(uri, request)
      request["User-Agent"] = user_agent
      request["Accept"] = "application/json"

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout:, read_timeout:) do |http|
        http.request(request)
      end

      case response
      when Net::HTTPSuccess then JSON.parse(response.body)
      when Net::HTTPUnauthorized then raise Unauthorized, "#{uri.host} refused the credentials"
      when Net::HTTPNotFound then raise GameMetadata::NotFound, "#{uri.host} has no #{uri.path}"
      else raise HTTPError.new("#{uri.host} answered #{response.code}", status: response.code.to_i, body: response.body.to_s)
      end
    rescue *NETWORK_ERRORS, JSON::ParserError => error
      raise GameMetadata::Error, "#{uri.host}: #{error.class}: #{error.message}"
    end
end
