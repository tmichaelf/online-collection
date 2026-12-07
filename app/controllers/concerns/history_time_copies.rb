# For History Time pages: which issues the signed-in collector owns, so shelves can mark them and
# pages can show how far along each publication's run is. Signed out, there's nothing to mark.
module HistoryTimeCopies
  extend ActiveSupport::Concern

  included do
    helper_method :owned_issue_ids
  end

  private
    def owned_issue_ids
      return unless user_signed_in?

      @owned_issue_ids ||= current_user.history_time_copies.pluck(:issue_id).to_set
    end
end
