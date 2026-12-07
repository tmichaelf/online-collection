# A collector's copy of a History Time issue. Their magazine tracker is every Copy they hold,
# public like their box collection, and it shows how close they are to a full run of each publication.
class HistoryTime::Copy < ApplicationRecord
  belongs_to :user
  belongs_to :issue

  validates :issue_id, uniqueness: { scope: :user_id, message: "is already in this collection" }
end
