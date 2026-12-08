# One PriceCharting game's current values by condition, shown inside its search result on the
# Find on PriceCharting page before the admin links it.
class Admin::PricechartingPreviewComponent < ApplicationComponent
  # With +product+, the game's name on PriceCharting is shown above its prices, linked to its page,
  # as for the linked game at the top of the page.
  def initialize(quotes:, product: nil, failed: false)
    @quotes = quotes.to_a.sort_by { |quote| TitlePrice.conditions.keys.index(quote.condition) }
    @product = product
    @failed = failed
  end

  def call
    safe_join([ name, values ].compact)
  end

  private
    def name
      return unless @product

      link_to(@product.name, @product.url, target: "_blank", rel: "noopener", class: "pc-result__link pc-preview__name")
    end

    def values
      return tag.p("Couldn't load its prices just now.", class: "pc-preview pc-preview--empty") if @failed
      return tag.p("PriceCharting has no prices for this one yet.", class: "pc-preview pc-preview--empty") if @quotes.empty?

      tag.dl(class: "pc-preview") do
        safe_join(@quotes.map do |quote|
          tag.div(class: "pc-preview__value") do
            safe_join([ tag.dt(TitlePrice.condition_label(quote.condition)), " ", tag.dd(helpers.number_to_currency(quote.amount_cents / 100.0)) ])
          end
        end)
      end
    end
end
