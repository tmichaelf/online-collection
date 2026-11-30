# A collector's notes on their copy become rich text (Action Text), shown on the title page.
# Any plain text notes already saved move across, one paragraph per blank-line-separated block.
class MoveCollectionItemNotesToRichText < ActiveRecord::Migration[8.1]
  def up
    now = Time.current
    select_rows("SELECT id, notes FROM collection_items WHERE notes <> ''").each do |id, notes|
      body = notes.strip.split(/\n{2,}/).map { |paragraph| "<div>#{ERB::Util.html_escape(paragraph.strip).gsub("\n", "<br>")}</div>" }.join
      execute <<~SQL
        INSERT INTO action_text_rich_texts (name, body, record_type, record_id, created_at, updated_at)
        VALUES ('notes', #{quote(body)}, 'CollectionItem', #{Integer(id)}, #{quote(now)}, #{quote(now)})
      SQL
    end

    remove_column :collection_items, :notes
  end

  def down
    add_column :collection_items, :notes, :text

    execute <<~SQL
      UPDATE collection_items SET notes = action_text_rich_texts.body
      FROM action_text_rich_texts
      WHERE action_text_rich_texts.record_type = 'CollectionItem'
        AND action_text_rich_texts.record_id = collection_items.id
        AND action_text_rich_texts.name = 'notes'
    SQL
    execute "DELETE FROM action_text_rich_texts WHERE record_type = 'CollectionItem' AND name = 'notes'"
  end
end
