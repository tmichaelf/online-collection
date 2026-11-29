# For controllers nested under a title (/titles/:title_id/...): loads it as @title.
module TitleScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_title
  end

  private
    def set_title
      @title = Title.find(params.expect(:title_id))
    end
end
