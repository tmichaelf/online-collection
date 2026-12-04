# A shelf of History Time issues under a bronze plaque, such as "Volume XVII" or a publication's
# name. It wears the title shelf's styles (.title-shelf), so both wings of the archive match.
class HistoryTime::IssueShelfComponent < ApplicationComponent
  # owned_issue_ids are the issues the signed-in collector owns, which their cards mark.
  def initialize(label:, issues:, publication:, owned_issue_ids: nil)
    @label = label
    @issues = issues
    @publication = publication
    @owned_issue_ids = owned_issue_ids
  end

  def render?
    @issues.any?
  end

  def call
    tag.section class: "title-shelf issue-shelf", aria: { labelledby: heading_id } do
      safe_join([
        tag.h2(tag.span(@label, class: "title-shelf__plaque"), id: heading_id, class: "title-shelf__label"),
        tag.div(class: "title-grid title-shelf__titles issue-shelf__issues") do
          safe_join(@issues.map { |issue| render HistoryTime::IssueCardComponent.new(issue:, publication: @publication, owned: @owned_issue_ids&.include?(issue.id)) })
        end
      ])
    end
  end

  private
    def heading_id
      "shelf-#{@publication.slug}-#{@label.parameterize}"
    end
end
