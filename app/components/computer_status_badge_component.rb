# Whether a collector's computer still runs, as a small engraved tag. Working machines glow.
class ComputerStatusBadgeComponent < ApplicationComponent
  def initialize(status:)
    @status = status.to_s
  end

  def call
    tag.span Computer.status_label(@status), class: [ "badge", "computer-status", "computer-status--#{@status.dasherize}" ]
  end

  def self.options
    Computer.statuses.keys.map { |status| [ Computer.status_label(status), status ] }
  end
end
