# Fetches a title's prices from each PriceGuide source and stores them as TitlePrice rows,
# replacing what that source said last time. Hand-typed values are never touched.
class Title::PriceRefresh
  # Seconds to wait between titles in refresh_all, to go easy on the sources.
  class_attribute :pause_between_titles, default: 1.0

  # Refreshes every title, yielding each with what happened: :updated, :unmatched or :failed.
  def self.refresh_all(titles)
    titles.find_each.with_index do |title, index|
      sleep pause_between_titles if index.positive? && pause_between_titles.positive?
      refresh = new(title)
      refresh.save
      yield title, refresh.result, refresh if block_given?
    end
  end

  attr_reader :title, :results

  def initialize(title, sources: PriceGuide.sources)
    @title = title
    @sources = sources
    @results = {}
  end

  # Asks each source, keeping each one's earlier prices when it fails. Returns true when any
  # source answered with prices.
  def save
    @sources.each do |source|
      quotes = source.quotes_for(title)
      @results[source.name] = quotes.present? ? :updated : :unmatched
      replace(source.name, quotes.to_a) if quotes
    rescue PriceGuide::Error => error
      Rails.logger.warn("[PriceRefresh] #{title.name} from #{source.name}: #{error.message}")
      @results[source.name] = :failed
    end

    title.prices.reset
    @results.value?(:updated)
  end

  # :updated when any source had prices, :failed when every source failed, else :unmatched.
  def result
    if @results.value?(:updated) then :updated
    elsif @results.any? && @results.values.all?(:failed) then :failed
    else :unmatched
    end
  end

  private
    def replace(source, quotes)
      now = Time.current

      TitlePrice.transaction do
        TitlePrice.where(title:, source:).where.not(condition: quotes.map(&:condition)).delete_all
        quotes.each do |quote|
          price = TitlePrice.find_or_initialize_by(title:, source:, condition: quote.condition)
          price.update!(amount_cents: quote.amount_cents, currency: quote.currency, url: quote.url, sample_size: quote.sample_size, checked_at: now)
        end
      end
    end
end
