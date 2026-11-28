class CreateTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :tokens do |t|
      t.integer :scene_id
      t.integer :member_id
      t.decimal :x_percent
      t.decimal :y_percent

      t.timestamps
    end

    add_index(:tokens, [:scene_id, :member_id], :unique => true)
  end
end
