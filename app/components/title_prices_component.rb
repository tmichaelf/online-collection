# What the title sells for, from each source side by side: one row per source, one column per
# condition any source has a value for, and when each was last checked. Above the table, the
# spread of values for a complete boxed copy, the condition most collectors care about.
class TitlePricesComponent < ApplicationComponent
  def initialize(title:)
    @title = title
    @prices = title.prices.to_a.select(&:persisted?)
  end

  def render?
    @prices.any?
  end

  def call
    safe_join([ summary, table, note ].compact)
  end

  private
    def conditions
      @conditions ||= TitlePrice.conditions.keys & @prices.map(&:condition)
    end

    def rows
      @prices.group_by(&:source).sort_by { |source, _| TitlePrice::SOURCES.keys.index(source) }
    end

    def summary
      condition = (%w[ complete sealed loose box_only ] & conditions).first
      range = @title.price_range(condition)
      sources = @prices.count { |price| price.condition == condition }

      tag.p(class: "title-prices__summary") do
        safe_join([
          tag.span(TitlePrice.condition_label(condition), class: "title-prices__summary-label"),
          tag.strong(range.minmax.uniq.map { |cents| money(cents) }.join(" – "), class: "title-prices__summary-value"),
          tag.span(sources == 1 ? "from 1 source" : "across #{sources} sources", class: "title-prices__summary-sources")
        ], " ")
      end
    end

    def table
      tag.div(class: "title-prices__scroll") do
        tag.table(class: "title-prices") do
          safe_join([
            tag.thead(tag.tr(safe_join([
              tag.th("Source", scope: "col"),
              *conditions.map { |condition| tag.th(TitlePrice.condition_label(condition), scope: "col", class: "title-prices__amount") },
              tag.th("Checked", scope: "col")
            ]))),
            tag.tbody(safe_join(rows.map { |source, prices| row(source, prices) }))
          ])
        end
      end
    end

    def row(source, prices)
      by_condition = prices.index_by(&:condition)
      url = prices.filter_map(&:url).first
      checked_at = prices.map(&:checked_at).max

      tag.tr do
        safe_join([
          tag.th(source_cell(source, url, prices), scope: "row"),
          *conditions.map { |condition| tag.td(amount_cell(by_condition[condition]), class: "title-prices__amount", data: { label: TitlePrice.condition_label(condition) }) },
          tag.td(tag.time(checked_at.strftime("%b %-d, %Y"), datetime: checked_at.iso8601, title: "#{helpers.time_ago_in_words(checked_at)} ago"), class: "title-prices__checked", data: { label: "Checked" })
        ])
      end
    end

    def source_cell(source, url, prices)
      label = url ? link_to(TitlePrice.source_label(source), url, rel: "noopener external", target: "_blank") : TitlePrice.source_label(source)
      samples = prices.filter_map(&:sample_size).max
      return label unless samples

      safe_join([ label, " ", tag.span("#{samples} #{"sale".pluralize(samples)}", class: "title-prices__samples") ])
    end

    def amount_cell(price)
      price ? money(price.amount_cents) : tag.span("—", class: "title-prices__none", aria: { label: "No value" })
    end

    def money(cents)
      helpers.number_to_currency(cents / 100.0, precision: cents % 100 == 0 ? 0 : 2)
    end

    def note
      tag.p("Prices are in US dollars and change over time: a guide to what copies sell for, not an offer.", class: "title-prices__note")
    end
end
