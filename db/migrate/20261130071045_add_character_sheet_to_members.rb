class AddCharacterSheetToMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :members, :occupation, :string
    add_column :members, :age, :integer
    add_column :members, :bio, :text
    add_column :members, :san, :integer
    add_column :members, :hp, :integer
    add_column :members, :hp_max, :integer
    add_column :members, :mp, :integer
    add_column :members, :luck, :integer
    add_column :members, :str, :integer
    add_column :members, :con, :integer
    add_column :members, :siz, :integer
    add_column :members, :dex, :integer
    add_column :members, :app, :integer
    add_column :members, :int, :integer
    add_column :members, :pow, :integer
    add_column :members, :edu, :integer
  end
end
