# How many of a publication's issues a collector owns: "34 of 120", 28%.
HistoryTime::Progress = Data.define(:owned, :total) do
  # Progress for each publication, by publication id, from one count of the collector's copies.
  def self.by_publication(user, publications)
    owned = user ? user.history_time_copies.joins(:issue).group("history_time_issues.publication_id").count : {}
    totals = HistoryTime::Issue.where(publication: publications).group(:publication_id).count

    publications.to_h { |publication| [ publication.id, new(owned: owned.fetch(publication.id, 0), total: totals.fetch(publication.id, 0)) ] }
  end

  def self.for(user, publication)
    by_publication(user, [ publication ]).fetch(publication.id)
  end

  # Rounded down, so a run is only 100% once every issue is there.
  def percent
    total.zero? ? 0 : owned * 100 / total
  end

  def complete?
    total.positive? && owned >= total
  end

  def missing
    total - owned
  end
end
