# Which collectors hold this title, and in what condition. Their notes have a section of their own (CollectorNotesComponent).
class TitleHoldingsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
    @items = title.collection_items.includes(:user).sort_by { |item| item.user.username.downcase }
  end

  def render?
    @items.any?
  end

  def call
    tag.ul class: "title-holdings" do
      safe_join(@items.map do |item|
        tag.li(class: "title-holdings__item") do
          safe_join([ link_to(item.user.username, helpers.collector_path(item.user.username)), render(ConditionBadgeComponent.new(condition: item.condition)) ])
        end
      end)
    end
  end
end
