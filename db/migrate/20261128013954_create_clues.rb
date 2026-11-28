class CreateClues < ActiveRecord::Migration[8.1]
  def change
    create_table :clues do |t|
      t.integer :scene_id
      t.string :title
      t.text :description
      t.string :image
      t.decimal :x_percent
      t.decimal :y_percent

      t.timestamps
    end
  end
end
