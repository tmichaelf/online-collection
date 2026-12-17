ActiveAdmin.register Title do
  menu priority: 2
  actions :all, except: :show
  config.sort_order = "name_asc"

  permit_params :name, :publisher, :developer, :release_year, :released_on, :series, :genre, :platform, :description,
    :edition, :product_code, :media, :box_contents, :system_requirements,
    :storyline, :alternative_names, :themes, :game_modes, :player_perspectives, :engine, :designers, :composers,
    :critic_score, :critic_review_count,
    :wikidata_id, :igdb_url, :wikipedia_url, :steam_app_id, :pricecharting_id, :base_title_id, :box_format,
    :box_width_mm, :box_height_mm, :box_depth_mm,
    :admin_notes,
    *Title::SCANNED_FACES.map { |face| Title.face_attribute(face) },
    prices_attributes: %i[ id condition amount url ]

  # The dashboard's to-do list links here with q[needing]=photos and the like.
  filter :needing, label: "Still needs", as: :select, collection: -> { Title::NEEDS.map { |need| [ Title.need_label(need), need ] } }
  filter :name_cont, label: "Name"
  filter :box_format_eq, label: "Box", as: :select, collection: -> { Title.box_format_options }
  filter :publisher_cont, label: "Publisher"
  filter :developer_cont, label: "Developer"
  filter :platform_cont, label: "Platform"
  filter :genre_cont, label: "Genre"
  filter :series_cont, label: "Series"
  filter :release_year_eq, label: "Year"

  # When the list is narrowed to one to-do item, say which and how many, in place of
  # ActiveAdmin's "Still needs equals photos".
  config.current_filters = false

  sidebar "To do", only: :index, if: -> { params.dig(:q, :needing).in?(Title::NEEDS) }, partial: "admin/titles/need", priority: 0

  # The title form's admin notes sit in the sidebar on the right, kept in view while the form scrolls.
  # The editor lives outside the <form>, so it joins it through the form attribute (see the partial).
  sidebar "Admin notes", only: %i[ new create edit update ], partial: "admin/titles/notes", class: "admin-notes-sidebar"

  # The last few saved changes under the notes, with a link to the title's full history.
  sidebar "Recent changes", only: %i[ edit update ], partial: "admin/titles/recent_changes", class: "recent-changes-sidebar"

  index title: "Titles", download_links: false do
    need = params.dig(:q, :needing)

    column "Cover", class: "admin-table__cover" do |title|
      render BoxCoverComponent.new(title: title)
    end
    column :name, sortable: :name do |title|
      text_node link_to(title.name, edit_admin_title_path(title))
      span "Expansion for #{title.base_title.name}", class: "muted admin-table__expansion" if title.base_title
      span "Small box", class: "muted admin-table__expansion" if title.small_box?
    end
    column :publisher
    column "Year", :release_year, sortable: :release_year
    column "Photos" do |title|
      text_node "#{Title::FACES.size - title.missing_faces.size} of #{Title::FACES.size}"
      if need == "photos" && title.missing_faces.any?
        span "missing #{title.missing_faces.map { |face| Title.face_label(face).downcase }.to_sentence}", class: "muted admin-table__missing"
      end
    end
    column "Notes", class: "admin-table__notes" do |title|
      truncate title.admin_notes.to_plain_text.squish, length: 80
    end
    actions defaults: false, class: "admin-table__actions" do |title|
      item "Edit", edit_admin_title_path(title)
      item "Refresh", admin_title_metadata_refresh_path(title), title: "Refresh metadata"
      item "Find on PriceCharting", admin_title_pricecharting_link_path(title) if need == "pricecharting"
      item "Prices", admin_title_price_refresh_path(title), method: :post, title: "Refresh prices" if PriceGuide.sources.any?
      item "View", title_path(title)
      item "Delete", admin_title_path(title), method: :delete, data: { confirm: "Delete #{title.name} and all its photos?" }
    end
  end

  form partial: "form", title: ->(title) { title.new_record? ? "New title" : title.name }

  config.clear_action_items!

  action_item :new_title, only: :index do
    link_to "New title", new_admin_title_path, class: "button"
  end

  action_item :refresh_metadata, only: :edit do
    link_to "Refresh metadata", admin_title_metadata_refresh_path(resource), class: "button button--ghost"
  end

  action_item :steam_link, only: :edit do
    link_to "Find on Steam", admin_title_steam_link_path(resource), class: "button button--ghost"
  end

  action_item :pricecharting_link, only: :edit, if: -> { PriceGuide::PriceCharting.available? } do
    link_to "Find on PriceCharting", admin_title_pricecharting_link_path(resource), class: "button button--ghost"
  end

  action_item :refresh_prices, only: :edit, if: -> { PriceGuide.sources.any? } do
    button_to "Refresh prices", admin_title_price_refresh_path(resource), class: "button button--ghost", form: { class: "button_to--inline" }
  end

  action_item :history, only: :edit do
    link_to "History", admin_title_history_path(resource), class: "button button--ghost"
  end

  action_item :view, only: :edit do
    link_to "View public page", title_path(resource), class: "button button--ghost"
  end

  action_item :another_title, only: :edit do
    link_to "New title", new_admin_title_path, class: "button button--ghost"
  end

  controller do
    def scoped_collection
      super.with_attached_faces.with_rich_text_admin_notes.includes(:base_title)
    end

    # Straight to the new title's edit page, which offers to add the next box.
    def create
      create! do |success, _failure|
        success.html { redirect_to edit_admin_title_path(resource), flash: { title_added: true } }
      end
    end

    def update
      update! do |success, _failure|
        success.html { redirect_to edit_admin_title_path(resource), notice: "Title saved." }
      end
    end

    def destroy
      if resource.destroy
        redirect_to admin_titles_path, notice: "#{resource.name} was deleted.", status: :see_other
      else
        redirect_to edit_admin_title_path(resource), alert: resource.errors.full_messages.to_sentence, status: :see_other
      end
    end
  end
end
