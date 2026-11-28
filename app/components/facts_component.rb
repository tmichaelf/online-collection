# A catalogue-card definition list from label => value pairs, skipping blank values.
class FactsComponent < ApplicationComponent
  def initialize(facts, class_name: nil)
    @facts = facts.compact_blank
    @class_name = class_name
  end

  def render?
    @facts.any?
  end

  def call
    tag.dl class: [ "facts", @class_name ] do
      safe_join(@facts.map { |label, value| safe_join([ tag.dt(label), tag.dd(value) ]) })
    end
  end
end
