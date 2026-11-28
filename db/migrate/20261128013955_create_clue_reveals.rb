class CreateClueReveals < ActiveRecord::Migration[8.1]
  def change
    create_table :clue_reveals do |t|
      t.integer :clue_id
      t.integer :member_id

      t.timestamps
    end
  end
end
