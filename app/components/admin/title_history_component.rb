# A list of saved changes to titles (Title::Change), newest first: who made each one, when, and
# each field's value before and after. On the history of every title it also names the title.
# Compact, as in the title form's sidebar, it says only which fields changed.
class Admin::TitleHistoryComponent < ApplicationComponent
  def initialize(changes:, show_title: false, compact: false)
    @changes = changes
    @show_title = show_title
    @compact = compact
  end

  private
    attr_reader :changes

    def show_title? = @show_title
    def compact? = @compact

    def title_link(change)
      if change.item_id.in?(existing_title_ids)
        link_to change.title_name, helpers.admin_title_history_path(change.item_id)
      else
        tag.span change.title_name, class: "title-history__gone"
      end
    end

    def existing_title_ids
      @existing_title_ids ||= Title.where(id: changes.map(&:item_id).uniq).ids
    end

    def timestamp(change)
      tag.time "#{time_ago_in_words(change.created_at)} ago", datetime: change.created_at.iso8601,
        title: change.created_at.to_fs(:long)
    end

    # "Edited publisher and genre", for the compact list.
    def summary(change)
      labels = change.fields.map { |field| field.label.downcase }
      return change.event_label if change.created? || labels.empty?
      "#{change.event_label} #{labels.to_sentence}"
    end

    def display(value)
      value.nil? ? tag.span("blank", class: "title-history__blank") : value
    end
end
