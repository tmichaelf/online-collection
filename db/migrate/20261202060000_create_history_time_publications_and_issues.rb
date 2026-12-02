class CreateHistoryTimePublicationsAndIssues < ActiveRecord::Migration[8.1]
  def change
    create_table :history_time_publications do |t|
      t.string :name, null: false
      t.string :slug, null: false, index: { unique: true }
      t.string :publisher, null: false
      t.string :shop_product_type, null: false, index: { unique: true }
      t.string :shop_url
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    create_table :history_time_issues do |t|
      t.references :publication, null: false, foreign_key: { to_table: :history_time_publications }
      t.string :name, null: false
      t.string :number, null: false
      t.integer :volume
      t.integer :issue_number, null: false
      t.string :slug, null: false
      t.string :theme
      t.text :summary
      t.string :theme_articles, array: true, null: false, default: []
      t.string :feature_articles, array: true, null: false, default: []
      t.boolean :upcoming, null: false, default: false
      t.datetime :listed_at
      t.bigint :shop_product_id, null: false, index: { unique: true }
      t.string :shop_url
      t.string :cover_url
      t.timestamps

      t.index %i[ publication_id slug ], unique: true
    end
  end
end
