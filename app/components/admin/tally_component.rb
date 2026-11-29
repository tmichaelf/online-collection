# A labelled list of counts drawn as bars, such as titles per decade on the admin dashboard.
# Each row is [ label, count ] or [ label, count, url ].
class Admin::TallyComponent < ApplicationComponent
  def initialize(heading:, rows:, empty: "Nothing to count yet.")
    @heading = heading
    @rows = rows
    @empty = empty
  end

  def call
    tag.section class: "tally", aria: { label: @heading } do
      safe_join([ tag.h2(@heading, class: "tally__heading"), @rows.any? ? rows : tag.p(@empty, class: "empty") ])
    end
  end

  private
    def rows
      largest = @rows.map(&:second).max.to_f

      tag.dl class: "tally__rows" do
        safe_join(@rows.map do |label, count, url|
          tag.div class: "tally__row", style: "--tally-share: #{(count / largest * 100).round}%" do
            safe_join([
              tag.dt(url ? link_to(label, url) : label, class: "tally__label"),
              tag.dd(number_with_delimiter(count), class: "tally__count")
            ])
          end
        end)
      end
    end
end
