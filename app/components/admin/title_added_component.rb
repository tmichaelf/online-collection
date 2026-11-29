# Shown on the edit page straight after a title is created, so a run of new
# boxes can be catalogued one after another without going back to the list.
class Admin::TitleAddedComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def call
    tag.section class: "title-added", role: "status", aria: { labelledby: "title-added-heading" } do
      safe_join([
        tag.div(class: "title-added__text") do
          safe_join([
            tag.h2("#{@title.name} is in the archive", id: "title-added-heading", class: "title-added__heading"),
            tag.p("Add any missing box photos below, or move on to the next box.", class: "title-added__hint")
          ])
        end,
        tag.div(class: "title-added__actions") do
          safe_join([
            link_to("Add another title", helpers.new_admin_title_path, class: "button"),
            link_to("View public page", @title, class: "button button--ghost")
          ])
        end
      ])
    end
  end
end
