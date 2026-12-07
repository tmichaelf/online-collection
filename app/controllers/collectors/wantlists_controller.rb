# A collector's wantlist: the titles they're looking for. Public, like their collection.
class Collectors::WantlistsController < ApplicationController
  skip_before_action :authenticate_user!

  def show
    @collector = User.find_by!(username: params.expect(:collector_username))
    @wants = @collector.wants.includes(title: { front_image_attachment: :blob }).where(title: Title.visible_to(current_user)).by_title_name
  end
end
