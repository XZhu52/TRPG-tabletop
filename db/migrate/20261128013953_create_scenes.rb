class CreateScenes < ActiveRecord::Migration[8.1]
  def change
    create_table :scenes do |t|
      t.integer :campaign_id
      t.string :title
      t.text :description
      t.string :map_image

      t.timestamps
    end
  end
end
