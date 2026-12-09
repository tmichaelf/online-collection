# The spine wall: the left side of every box in the archive, shrunk down and stood side by side
# like boxes on a shelf seen edge on. Titles without a left side photo are left off and counted.
class Titles::SpinesController < ApplicationController
  skip_before_action :authenticate_user!

  def index
    titles = Title.visible_to(current_user)
    @titles = titles.with_face_photo("left").with_attached_left_image.alphabetical
    @unphotographed_count = titles.where.not(id: @titles.select(:id)).count
    @hidden_title_ids = current_user&.superadmin? ? @titles.where.not(id: Title.visible_to(nil).select(:id)).ids : []
  end
end
