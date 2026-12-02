# The catalogue entry for an issue: which magazine, which number, and when the publisher listed it.
# The shop doesn't give cover dates, so the date is when the issue appeared in the shop. Issues
# from before the shop moved in mid-2020 all share the date of that move.
class HistoryTime::IssueFactsComponent < ApplicationComponent
  def initialize(issue:)
    @issue = issue
  end

  def call
    render FactsComponent.new(facts, class_name: "issue-facts")
  end

  private
    attr_reader :issue

    def facts
      {
        "Publication" => link_to(issue.publication.name, helpers.history_time_publication_path(issue.publication)),
        "Publisher" => issue.publication.publisher,
        "Issue" => issue.number,
        "Volume" => issue.volume_numeral,
        "Theme" => issue.theme,
        "Listed" => listed,
        "Status" => ("Coming soon (pre-order)" if issue.upcoming?)
      }
    end

    def listed
      tag.time(l(issue.listed_at.to_date, format: :long), datetime: issue.listed_at.to_date.iso8601) if issue.listed_at
    end
end
