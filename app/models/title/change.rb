# One saved change to a title, read from a PaperTrail version: who made it, when, and each
# field's value before and after.
class Title::Change
  EVENTS = { "create" => "Added", "update" => "Edited", "destroy" => "Deleted" }.freeze

  # The fields that changed and what they changed from and to.
  Field = Data.define(:attribute, :from, :to) do
    def label = Title.human_attribute_name(attribute)
  end

  # Wraps versions, loading the people who made them in one query.
  def self.wrap(versions)
    versions = versions.to_a
    ids = versions.map(&:whodunnit).grep(/\A\d+\z/).uniq
    authors = User.where(id: ids).index_by { |user| user.id.to_s }
    versions.map { |version| new(version, author: authors[version.whodunnit]) }
  end

  attr_reader :version, :author

  delegate :id, :event, :created_at, :item_id, to: :version

  def initialize(version, author: nil)
    @version = version
    @author = author
  end

  def event_label
    EVENTS.fetch(event, event.humanize)
  end

  def created? = event == "create"
  def destroyed? = event == "destroy"

  # Who made the change: their username, or where it came from when nobody was signed in
  # (bin/rails console, a rake task such as titles:link_steam, or a seed).
  def author_name
    if author
      author.username
    elsif version.whodunnit.present? && !version.whodunnit.match?(/\A\d+\z/)
      version.whodunnit
    elsif version.whodunnit.present?
      "A deleted account"
    else
      "Console or task"
    end
  end

  # The title's name at the time, which still reads when the title has since been renamed or deleted.
  def title_name
    changes.dig("name", 1).presence || version.object&.dig("name") || "Title ##{item_id}"
  end

  # The fields that changed, in the order the admin form shows them. A new title lists the
  # fields it was created with; a deleted one lists none.
  def fields
    return [] if destroyed?

    changes.filter_map do |attribute, (from, to)|
      next if from.blank? && to.blank?
      Field.new(attribute:, from: readable(attribute, from), to: readable(attribute, to))
    end
  end

  private
    def changes
      version.object_changes || {}
    end

    # Plain values as typed; a few stored codes shown as the admin form labels them.
    def readable(attribute, value)
      return if value.blank?

      case attribute
      when "box_format" then Title::BoxFormats::LABELS.fetch(value, value)
      when "base_title_id" then Title.find_by(id: value)&.name || "Title ##{value}"
      when "released_on" then Date.parse(value).to_fs(:long)
      else value.to_s.strip
      end
    end
end
