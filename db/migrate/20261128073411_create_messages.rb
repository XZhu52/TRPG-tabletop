class CreateMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :messages do |t|
      t.integer :campaign_id
      t.integer :member_id
      t.text :body
      t.string :kind

      t.timestamps
    end

    add_index(:messages, [:campaign_id, :created_at])
  end
end
