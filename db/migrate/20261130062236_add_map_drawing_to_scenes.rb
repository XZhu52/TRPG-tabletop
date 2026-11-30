class AddMapDrawingToScenes < ActiveRecord::Migration[8.1]
  def change
    add_column :scenes, :map_drawing, :jsonb
  end
end
