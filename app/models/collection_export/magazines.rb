# The History Time issues the collector owns, in publication and issue order.
class CollectionExport::Magazines < CollectionExport
  def headers
    [ "Publication", "Issue", "Name", "Theme", "Added on" ]
  end

  def records
    user.history_time_copies
      .joins(issue: :publication)
      .includes(issue: :publication)
      .merge(HistoryTime::Publication.in_order)
      .merge(HistoryTime::Issue.oldest_first)
  end

  def row(copy)
    issue = copy.issue
    [ issue.publication.name, issue.number, issue.name, issue.theme, copy.created_at ]
  end
end
