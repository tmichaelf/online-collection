# Which collectors are looking for this title, each linked to their wantlist.
class TitleWantsComponent < ApplicationComponent
  def initialize(title:)
    @collectors = title.wants.includes(:user).map(&:user).sort_by { |user| user.username.downcase }
  end

  def render?
    @collectors.any?
  end

  def call
    tag.ul class: "title-wants" do
      safe_join(@collectors.map do |collector|
        tag.li(link_to(collector.username, helpers.collector_wantlist_path(collector)), class: "title-wants__collector")
      end)
    end
  end
end
