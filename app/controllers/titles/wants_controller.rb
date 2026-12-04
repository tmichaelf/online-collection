# The signed-in collector wanting a title, or no longer wanting it. Each collector wants a title
# at most once, so it's a singular resource nested under the title: /titles/:title_id/want.
class Titles::WantsController < ApplicationController
  include TitleScoped

  def create
    want = current_user.wants.new(title: @title)

    if want.save
      redirect_to @title, notice: "Added to your wantlist."
    else
      redirect_to @title, alert: want.errors.full_messages.to_sentence
    end
  end

  def destroy
    current_user.wants.find_by!(title: @title).destroy
    redirect_back_or_to @title, notice: "Removed from your wantlist.", status: :see_other
  end
end
