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
  include ImageUpload

  has_one_attached(:avatar)
  validates_image_upload(:avatar)

  belongs_to(:campaign, :class_name => "Campaign", :foreign_key => "campaign_id", :required => true)
  belongs_to(:user, :class_name => "User", :foreign_key => "user_id", :required => true)

  has_many(:clue_reveals, :class_name => "ClueReveal", :foreign_key => "member_id", :dependent => :destroy)
  has_many(:messages, :class_name => "Message", :foreign_key => "member_id", :dependent => :nullify)
  has_many(:tokens, :class_name => "Token", :foreign_key => "member_id", :dependent => :destroy)

  # The Clue panel: every clue revealed to this member
  has_many(:revealed_clues, :through => :clue_reveals, :source => :clue)

  validates(:character_name, { :presence => true })
  validates(:role, { :inclusion => { :in => ["keeper", "investigator"] } })
  validates(:user_id, { :uniqueness => { :scope => :campaign_id, :message => "already has a seat in this campaign" } })
  validate(:keeper_role_matches_campaign_keeper)

  # The name shown at the table: the character, or the Keeper's own name
  def display_name
    if self.keeper?
      return self.user.display_name
    else
      return self.character_name
    end
  end

  def keeper?
    return self.role == "keeper"
  end

  # What shows on the map and in the clue panel for this seat
  def visible_clues
    if self.keeper?
      return self.campaign.clues
    else
      return self.revealed_clues
    end
  end

  private

  # Only the campaign's keeper (campaigns.keeper_id) may hold the Keeper seat,
  # and the keeper may not hold any other seat.
  def keeper_role_matches_campaign_keeper
    if self.campaign.nil? || self.user_id.nil?
      return
    end

    is_campaign_keeper = self.user_id == self.campaign.keeper_id

    if self.role == "keeper" && !is_campaign_keeper
      self.errors.add(:role, "can only be keeper for the campaign's keeper")
    elsif self.role != "keeper" && is_campaign_keeper
      self.errors.add(:role, "must be keeper for the campaign's keeper")
    end
  end
end
