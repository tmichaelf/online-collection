# A computer on a collector's computers page: its photo, name, maker and year, and whether it runs.
class ComputerCardComponent < ApplicationComponent
  with_collection_parameter :computer

  def initialize(computer:)
    @computer = computer
  end

  def call
    tag.article class: "computer-card" do
      safe_join([
        link_to(helpers.collector_computer_path(@computer.user, @computer), class: "computer-card__link") do
          safe_join([
            tag.span(render(ComputerPhotoComponent.new(computer: @computer)), class: "computer-card__photo"),
            tag.h3(@computer.name, class: "computer-card__name")
          ])
        end,
        tag.p(@computer.byline, class: "computer-card__byline"),
        (tag.p(@computer.cpu, class: "computer-card__cpu") if @computer.cpu.present?),
        render(ComputerStatusBadgeComponent.new(status: @computer.status))
      ])
    end
  end
end
