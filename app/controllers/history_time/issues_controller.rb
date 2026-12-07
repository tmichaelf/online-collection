class HistoryTime::IssuesController < ApplicationController
  include HistoryTimeCopies

  skip_before_action :authenticate_user!

  def show
    @publication = HistoryTime::Publication.find_by!(slug: params.expect(:publication_slug))
    @issue = @publication.issues.with_attached_cover.find_by!(slug: params.expect(:slug))
  end
end
