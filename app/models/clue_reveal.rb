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
  validate(:member_is_an_investigator_in_the_clues_campaign)

  private

  # A clue can only be revealed to investigators of the campaign it belongs to.
  # (The keeper already sees every clue.)
  def member_is_an_investigator_in_the_clues_campaign
    if self.clue.nil? || self.member.nil?
      return
    end

    if self.member.campaign_id != self.clue.scene.campaign_id
      self.errors.add(:member, "must belong to the same campaign as the clue")
    elsif self.member.role != "investigator"
      self.errors.add(:member, "must be an investigator (the keeper already sees every clue)")
    end
  end
end
