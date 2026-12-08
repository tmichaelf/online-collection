# The "From price guides" panel in the admin title form's Market value section: what each price
# source last said about this title and when, with a button to fetch fresh prices right away.
#
# The button sits inside the title form but submits a separate small form (rendered after it,
# see #refresh_form) through the HTML form attribute, so it never sends the title's fields.
class Admin::PriceGuidesComponent < ApplicationComponent
  FORM_ID = "price-refresh-form"

  def initialize(title:)
    @title = title
    @prices = title.prices.reject(&:manual?).select(&:persisted?)
  end

  def render?
    @title.persisted?
  end

  def available? = PriceGuide.sources.any?

  def rows
    @prices.group_by(&:source).map do |source, prices|
      [ TitlePrice.source_label(source), prices.map { |price| "#{price.condition_label} #{helpers.number_to_currency(price.amount)}" }.join(" · "), prices.map(&:checked_at).max ]
    end
  end

  def checked(time)
    tag.time("#{helpers.time_ago_in_words(time)} ago", datetime: time.iso8601, title: time.strftime("%b %-d, %Y %-l:%M %p"))
  end

  # The form the Refresh prices button submits; render it outside the title form.
  def self.refresh_form(title, view_context)
    view_context.form_with(url: view_context.admin_title_price_refresh_path(title), id: FORM_ID, class: "visually-hidden") { "" }
  end
end
