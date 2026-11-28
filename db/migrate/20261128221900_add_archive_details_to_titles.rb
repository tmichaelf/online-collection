class AddArchiveDetailsToTitles < ActiveRecord::Migration[8.1]
  def change
    change_table :titles, bulk: true do |t|
      t.date :released_on
      t.string :series
      t.string :edition
      t.string :product_code
      t.string :media
      t.text :box_contents
      t.text :system_requirements
      t.string :wikidata_id
      t.string :igdb_url
      t.string :wikipedia_url
    end

    add_index :titles, :series
  end
end
