class Admin::DashboardController < Admin::BaseController
  def show
    @title_count = Title.count
    @user_count = User.count
    @copy_count = CollectionItem.count
    @need_counts = Title.need_counts
    @fully_photographed_count = @title_count - @need_counts["photos"]
    @flip_cover_count = Title.with_flip_cover.count
    @decade_counts = Title.where.not(release_year: nil).group(Arel.sql("(release_year / 10) * 10")).order(Arel.sql("(release_year / 10) * 10")).count
    @undated_count = @need_counts["release_year"]
    @platform_counts = Title.where.not(platform: [ nil, "" ]).group(:platform).order(count_all: :desc, platform: :asc).limit(8).count
    @condition_counts = CollectionItem.group(:condition).count
    @recent_titles = Title.order(created_at: :desc).limit(5)
  end
end
