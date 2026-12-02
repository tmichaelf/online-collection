# The "Sign in with Steam" button on the sign in and sign up pages, and "Connect Steam" on the
# account page. It POSTs (with the CSRF token) to OmniAuth, which sends the visitor to Steam.
# Turbo is off for it because a fetch can't follow the redirect to Steam's site.
# Hidden when no Steam Web API key is configured, since Steam sign-in can't work without one.
class SteamSignInComponent < ApplicationComponent
  def self.available?
    Rails.application.credentials.dig(:steam, :web, :api_key).present?
  end

  # divider adds an "or" rule under the button, for pages where the email form follows.
  def initialize(label: "Sign in with Steam", divider: false)
    @label = label
    @divider = divider
  end

  def call
    tag.div(class: "steam-sign-in-panel") do
      safe_join([ button, (tag.p("or with email", class: "sign-in-divider") if @divider) ].compact)
    end
  end

  def render?
    self.class.available?
  end

  private
    def button
      button_to helpers.user_steam_omniauth_authorize_path, class: "steam-sign-in", form: { data: { turbo: false } } do
        safe_join([ icon, tag.span(@label) ])
      end
    end

    # A plain game controller glyph rather than Steam's logo.
    def icon
      tag.svg(viewBox: "0 0 24 24", width: 20, height: 20, aria: { hidden: true }, focusable: "false", class: "steam-sign-in__icon") do
        safe_join([
          tag.path(d: "M7 7h10a5 5 0 0 1 4.8 6.4l-1.2 4A2.5 2.5 0 0 1 16.4 18L14 15h-4l-2.4 3a2.5 2.5 0 0 1-4.2-.6l-1.2-4A5 5 0 0 1 7 7z",
            fill: "none", stroke: "currentColor", "stroke-width": "1.6", "stroke-linejoin": "round"),
          tag.path(d: "M7.5 10v3M6 11.5h3", stroke: "currentColor", "stroke-width": "1.6", "stroke-linecap": "round"),
          tag.circle(cx: "16", cy: "10.5", r: "1", fill: "currentColor"),
          tag.circle(cx: "17.5", cy: "13", r: "1", fill: "currentColor")
        ])
      end
    end
end
