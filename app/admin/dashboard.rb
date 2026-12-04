ActiveAdmin.register_page "Dashboard" do
  menu priority: 1

  content title: "Admin" do
    render "admin/dashboard/dashboard"
  end

  action_item :new_title do
    link_to "New title", new_admin_title_path, class: "button"
  end

  controller do
    before_action :load_stats, only: :index

    private
      def load_stats
        @title_count = Title.count
        @user_count = User.count
        @copy_count = CollectionItem.count
        @computer_count = Computer.count
        @need_counts = Title.need_counts
        @fully_photographed_count = @title_count - @need_counts["photos"]
        @flip_cover_count = Title.with_flip_cover.count
        @flip_up_cover_count = Title.with_flip_up_cover.count
        @decade_counts = Title.where.not(release_year: nil).group(Arel.sql("(release_year / 10) * 10")).order(Arel.sql("(release_year / 10) * 10")).count
        @undated_count = @need_counts["release_year"]
        @platform_counts = Title.where.not(platform: [ nil, "" ]).group(:platform).order(count_all: :desc, platform: :asc).limit(8).count
        @condition_counts = CollectionItem.group(:condition).count
        @recent_titles = Title.order(created_at: :desc).limit(5)
      end
  end
end
