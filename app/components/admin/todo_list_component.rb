# The admin dashboard's to-do list: each kind of gap in the archive's records, how many
# titles have it, and a link to those titles. Tasks with nothing left to do are left out.
class Admin::TodoListComponent < ApplicationComponent
  Task = Data.define(:need, :label, :count, :steps)

  def initialize(need_counts:)
    @need_counts = need_counts
  end

  def tasks
    [
      task("photos", "Photograph boxes", steps: Title::FACES),
      task("flip_up_cover", "Finish flip-up covers"),
      task("measurements", "Measure boxes"),
      task(nil, "Fill in details", steps: Title::DETAIL_FIELDS.map(&:to_s)),
      task("references", "Add reference links"),
      (task("pricecharting", "Link games on PriceCharting") if PriceGuide::PriceCharting.available?),
      task("notes", "Follow up on admin notes")
    ].compact.select { |task| task.count.positive? }
  end

  def titles_label(count)
    pluralize(count, "title")
  end

  def step_label(need)
    case need
    when *Title::FACES then Title.face_label(need)
    else Title.human_attribute_name(need)
    end
  end

  private
    def task(need, label, steps: [])
      steps = steps.map { |step| [ step, @need_counts.fetch(step) ] }.select { |_, count| count.positive? }
      count = need ? @need_counts.fetch(need) : steps.sum { |_, count| count }
      Task.new(need: need, label: label, count: count, steps: steps)
    end
end
