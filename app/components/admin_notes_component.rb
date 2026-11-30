# A title's admin notes, such as "Rescan bottom", shown on the title page to superadmins only.
# Visitors and collectors never see it, and it stays out of the way when there are no notes.
class AdminNotesComponent < ApplicationComponent
  def initialize(title:, user:)
    @title = title
    @user = user
  end

  def render?
    @user&.superadmin? && @title.admin_notes.present?
  end

  def call
    tag.aside class: "admin-notes", aria: { labelledby: "admin-notes-heading" } do
      safe_join([
        tag.header(class: "admin-notes__header") do
          safe_join([
            tag.h2("Admin notes", id: "admin-notes-heading", class: "admin-notes__heading"),
            tag.span("Only superadmins see this", class: "admin-notes__badge"),
            link_to("Edit notes", helpers.edit_admin_title_path(@title, anchor: "admin-notes"), class: "admin-notes__edit")
          ])
        end,
        tag.div(@title.admin_notes, class: "admin-notes__body")
      ])
    end
  end
end
