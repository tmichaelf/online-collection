# A collector's magazine tracker: every History Time issue, lit where they own it, with how far
# along each publication's run is. Public, like their collection. On their own tracker each issue
# is a toggle, so a run of issues can be ticked off in one sitting.
class Collectors::MagazinesController < ApplicationController
  FILTERS = %w[ all missing owned ].freeze

  skip_before_action :authenticate_user!

  def show
    @collector = User.find_by!(username: params.expect(:collector_username))
    @filter = FILTERS.include?(params[:show]) ? params[:show] : "all"
    @publications = HistoryTime::Publication.in_order.to_a
    @issues = HistoryTime::Issue.where(publication: @publications).oldest_first.group_by(&:publication_id)
    @progress = HistoryTime::Progress.by_publication(@collector, @publications)
    @owned_issue_ids = @collector.history_time_copies.pluck(:issue_id).to_set
  end
end
