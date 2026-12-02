class HistoryTime::PublicationsController < ApplicationController
  LATEST_ISSUES = 6

  skip_before_action :authenticate_user!

  def index
    @publications = HistoryTime::Publication.in_order
  end

  def show
    @publication = HistoryTime::Publication.find_by!(slug: params.expect(:slug))
    @shelves = HistoryTime::Issue.shelve(@publication.issues.newest_first.with_attached_cover)
  end
end
