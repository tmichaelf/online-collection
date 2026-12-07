# Site-wide settings the superadmin changes on /admin/settings. The table holds a single row,
# Setting.instance, made with the defaults the first time it is asked for.
class CreateSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :settings do |t|
      t.string :title_visibility, null: false, default: "every_title"

      t.timestamps
    end
  end
end
