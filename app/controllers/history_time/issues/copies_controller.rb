# The signed-in collector marking a History Time issue as owned, or not any more. Each collector
# owns an issue at most once, so it's a singular resource under the issue:
# /history-time/ancient-warfare/xvii-6/copy.
#
# From the magazine tracker or an issue page the answer is a Turbo Stream that relights the issue
# and the publication's progress in place, so ticking off a run of issues never loses your place.
class HistoryTime::Issues::CopiesController < ApplicationController
  before_action :set_issue

  def create
    current_user.history_time_copies.create_or_find_by!(issue: @issue)
    respond_with_copy owned: true, notice: "Added #{@issue.name} to your magazines."
  end

  def destroy
    current_user.history_time_copies.find_by!(issue: @issue).destroy
    respond_with_copy owned: false, notice: "Removed #{@issue.name} from your magazines."
  end

  private
    def set_issue
      @publication = HistoryTime::Publication.find_by!(slug: params.expect(:publication_slug))
      @issue = @publication.issues.find_by!(slug: params.expect(:issue_slug))
    end

    def respond_with_copy(owned:, notice:)
      @owned = owned
      respond_to do |format|
        format.turbo_stream do
          @progress = HistoryTime::Progress.for(current_user, @publication)
          render :update
        end
        format.html { redirect_back_or_to history_time_publication_issue_path(@publication, @issue), notice:, status: :see_other }
      end
    end
end
