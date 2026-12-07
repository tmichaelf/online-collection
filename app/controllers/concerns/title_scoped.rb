# For controllers nested under a title (/titles/:title_id/...): loads it as @title, if the
# current user can see it (see Title::Visibility).
module TitleScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_title
  end

  private
    def set_title
      @title = Title.visible_to(current_user).find(params.expect(:title_id))
    end
end
