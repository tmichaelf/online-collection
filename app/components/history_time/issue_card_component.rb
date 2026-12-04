# One issue on a History Time shelf: its cover, number and theme. Built from the same parts as
# a title card (.title-card), so it stands on the bronze shelves the same way.
class HistoryTime::IssueCardComponent < ApplicationComponent
  # owned marks the signed-in collector's own copies. It's nil when no one is signed in.
  def initialize(issue:, publication: issue.publication, owned: nil)
    @issue = issue
    @publication = publication
    @owned = owned
  end

  def call
    tag.article class: [ "title-card", "issue-card", { "issue-card--owned": @owned } ] do
      safe_join([
        link_to(helpers.history_time_publication_issue_path(@publication, @issue), class: "title-card__link") do
          safe_join([
            tag.span(render(HistoryTime::IssueCoverComponent.new(issue: @issue)), class: "title-card__cover"),
            tag.p("Issue #{@issue.number}", class: "title-card__record"),
            tag.h3(@issue.headline, class: "title-card__name")
          ])
        end,
        (tag.p("Coming soon", class: "title-card__byline issue-card__upcoming") if @issue.upcoming?),
        (tag.p("In my magazines", class: "issue-card__owned") if @owned)
      ])
    end
  end
end
