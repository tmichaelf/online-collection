# The form on the refresh metadata page: each field the game database would change, with its
# value now and the new one side by side, and a tick box to take the new value.
class Admin::MetadataChangesComponent < ApplicationComponent
  def initialize(refresh:)
    @refresh = refresh
  end

  private
    attr_reader :refresh

    delegate :title, :game, :changes, to: :refresh

    def label(change)
      Title.human_attribute_name(change.attribute)
    end

    def display(value)
      return tag.span("blank", class: "metadata-changes__blank") if value.blank?

      text = value.respond_to?(:to_fs) && !value.is_a?(String) ? value.to_fs(:long) : value.to_s
      helpers.truncate(text.split("\n").join(", "), length: 280, separator: " ")
    end
end
