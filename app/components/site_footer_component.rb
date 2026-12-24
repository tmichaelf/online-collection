# The footer on every page, the admin pages included: the archive's name and what it is,
# links to its sections and to the visitor's own pages, a feature request call to action
# that opens an email to Michael, and the copyright line.
class SiteFooterComponent < ApplicationComponent
  FEATURE_REQUEST_EMAIL = "michaelferretti.new@gmail.com".freeze
  FEATURE_REQUEST_SUBJECT = "Game Box Archive feature request".freeze

  # user is the signed in visitor, or nil.
  def initialize(user:, year: Date.current.year)
    @user = user
    @year = year
  end

  private
    attr_reader :user, :year

    def feature_request_email = FEATURE_REQUEST_EMAIL

    def feature_request_href
      "mailto:#{FEATURE_REQUEST_EMAIL}?subject=#{ERB::Util.url_encode(FEATURE_REQUEST_SUBJECT)}"
    end
end
