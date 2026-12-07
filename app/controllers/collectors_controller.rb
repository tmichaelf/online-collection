class CollectorsController < ApplicationController
  skip_before_action :authenticate_user!

  def index
    @collectors = User.order(:username)
  end

  def show
    @collector = User.find_by!(username: params.expect(:username))
    @collection_items = @collector.collection_items.includes(title: { front_image_attachment: :blob }).where(title: Title.visible_to(current_user)).by_title_name
  end
end
