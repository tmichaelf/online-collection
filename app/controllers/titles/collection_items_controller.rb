# The signed-in collector's copy of a title. Each collector holds at most one per title,
# so it's a singular resource nested under the title: /titles/:title_id/collection_item.
class Titles::CollectionItemsController < ApplicationController
  before_action :set_title
  before_action :set_collection_item, only: %i[ update destroy ]

  def create
    @collection_item = Current.user.collection_items.new(collection_item_params.merge(title: @title))

    if @collection_item.save
      redirect_to @title, notice: "Added to your collection."
    else
      redirect_to @title, alert: @collection_item.errors.full_messages.to_sentence
    end
  end

  def update
    if @collection_item.update(collection_item_params)
      redirect_to @title, notice: "Collection updated."
    else
      redirect_to @title, alert: @collection_item.errors.full_messages.to_sentence
    end
  end

  def destroy
    @collection_item.destroy
    redirect_to @title, notice: "Removed from your collection.", status: :see_other
  end

  private
    def set_title
      @title = Title.find(params.expect(:title_id))
    end

    def set_collection_item
      @collection_item = Current.user.collection_items.find_by!(title: @title)
    end

    def collection_item_params
      params.expect(collection_item: %i[ condition notes acquired_on ])
    end
end
