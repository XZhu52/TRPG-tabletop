# == Schema Information
#
# Table name: clue_reveals
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  clue_id    :integer
#  member_id  :integer
#
class ClueReveal < ApplicationRecord
  belongs_to(:clue, :class_name => "Clue", :foreign_key => "clue_id", :required => true)
  belongs_to(:member, :class_name => "Member", :foreign_key => "member_id", :required => true)

  validates(:clue_id, { :uniqueness => { :scope => :member_id, :message => "is already revealed to this member" } })
end
