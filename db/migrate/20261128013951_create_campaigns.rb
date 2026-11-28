class CreateCampaigns < ActiveRecord::Migration[8.1]
  def change
    create_table :campaigns do |t|
      t.string :title
      t.text :description
      t.string :status
      t.string :invite_code
      t.integer :keeper_id
      t.integer :current_scene_id

      t.timestamps
    end
  end
end
