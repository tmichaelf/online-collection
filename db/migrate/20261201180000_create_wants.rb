class CreateWants < ActiveRecord::Migration[8.1]
  def change
    create_table :wants do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :title, null: false, foreign_key: true

      t.timestamps
    end
    add_index :wants, [ :user_id, :title_id ], unique: true
  end
end
