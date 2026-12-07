# A computer's hardware as a spec sheet: one engraved cell per part, such as Processor or Sound.
# Parts with several entries, like drives or expansion cards, list one per line.
class ComputerHardwareComponent < ApplicationComponent
  def initialize(computer:)
    @hardware = computer.hardware
  end

  def render?
    @hardware.any?
  end

  def call
    tag.dl class: "computer-hardware" do
      safe_join(@hardware.map { |label, value| part(label, value) })
    end
  end

  private
    def part(label, value)
      tag.div class: [ "computer-hardware__part", ("computer-hardware__part--list" if value.is_a?(Array)) ] do
        safe_join([ tag.dt(label, class: "computer-hardware__label"), tag.dd(details(value), class: "computer-hardware__value") ])
      end
    end

    def details(value)
      return value unless value.is_a?(Array)
      return value.first if value.one?

      tag.ul(class: "computer-hardware__list") { safe_join(value.map { |line| tag.li(line) }) }
    end
end
