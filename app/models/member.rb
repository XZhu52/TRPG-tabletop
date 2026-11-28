# == Schema Information
#
# Table name: members
#
#  id             :bigint           not null, primary key
#  character_name :string
#  role           :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  campaign_id    :integer
#  user_id        :integer
#
class Member < ApplicationRecord
  belongs_to(:campaign, :class_name => "Campaign", :foreign_key => "campaign_id", :required => true)
  belongs_to(:user, :class_name => "User", :foreign_key => "user_id", :required => true)

  has_many(:clue_reveals, :class_name => "ClueReveal", :foreign_key => "member_id", :dependent => :destroy)

  # The Clue panel: every clue revealed to this member
  has_many(:revealed_clues, :through => :clue_reveals, :source => :clue)

  validates(:character_name, { :presence => true })
  validates(:role, { :inclusion => { :in => ["keeper", "investigator"] } })
  validates(:user_id, { :uniqueness => { :scope => :campaign_id, :message => "already has a seat in this campaign" } })
end
