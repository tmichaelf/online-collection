# An expansion is a big box title of its own, with its own scans and owners, that adds to a base game.
class AddBaseTitleToTitles < ActiveRecord::Migration[8.1]
  def change
    add_reference :titles, :base_title, foreign_key: { to_table: :titles, on_delete: :nullify }, index: true
  end
end
