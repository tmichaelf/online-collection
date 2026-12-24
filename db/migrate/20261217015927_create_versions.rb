# PaperTrail's audit log: one row for each create, update or destroy of a tracked record,
# with the record as it was (object) and what changed (object_changes), both as jsonb.
class CreateVersions < ActiveRecord::Migration[8.1]
  def change
    create_table :versions do |t|
      t.string :item_type, null: false
      t.bigint :item_id, null: false
      t.string :event, null: false
      t.string :whodunnit
      t.jsonb :object
      t.jsonb :object_changes
      t.datetime :created_at
    end
    add_index :versions, %i[ item_type item_id ]
  end
end
