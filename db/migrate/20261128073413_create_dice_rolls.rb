class CreateDiceRolls < ActiveRecord::Migration[8.1]
  def change
    create_table :dice_rolls do |t|
      t.integer :message_id
      t.string :expression
      t.string :skill_name
      t.integer :target_value
      t.integer :total
      t.string :breakdown
      t.string :outcome

      t.timestamps
    end

    add_index(:dice_rolls, :message_id, :unique => true)
  end
end
