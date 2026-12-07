class HistoryTime::PublicationsController < ApplicationController
  include HistoryTimeCopies

  LATEST_ISSUES = 6

  skip_before_action :authenticate_user!

  def index
    @publications = HistoryTime::Publication.in_order.to_a
    @progress = HistoryTime::Progress.by_publication(current_user, @publications) if user_signed_in?
  end

  def show
    @publication = HistoryTime::Publication.find_by!(slug: params.expect(:slug))
    @shelves = HistoryTime::Issue.shelve(@publication.issues.newest_first.with_attached_cover)
    @progress = HistoryTime::Progress.for(current_user, @publication) if user_signed_in?
  end
end
