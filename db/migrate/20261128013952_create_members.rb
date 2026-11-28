class CreateMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :members do |t|
      t.integer :campaign_id
      t.integer :user_id
      t.string :character_name
      t.string :role

      t.timestamps
    end
  end
end
