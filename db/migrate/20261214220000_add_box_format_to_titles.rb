class AddBoxFormatToTitles < ActiveRecord::Migration[8.1]
  def change
    # Every title so far is a big box, so they all start as one.
    add_column :titles, :box_format, :string, default: "big_box", null: false
    add_index :titles, :box_format
  end
end
