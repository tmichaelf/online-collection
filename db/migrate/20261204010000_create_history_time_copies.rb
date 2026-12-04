class CreateHistoryTimeCopies < ActiveRecord::Migration[8.1]
  def change
    create_table :history_time_copies do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :issue, null: false, foreign_key: { to_table: :history_time_issues }

      t.timestamps
    end
    add_index :history_time_copies, [ :user_id, :issue_id ], unique: true
  end
end
