# == Schema Information
#
# Table name: campaigns
#
#  id               :bigint           not null, primary key
#  description      :text
#  invite_code      :string
#  status           :string
#  title            :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  current_scene_id :integer
#  keeper_id        :integer
#
class Campaign < ApplicationRecord
  belongs_to(:keeper, :class_name => "User", :foreign_key => "keeper_id", :required => true)
  belongs_to(:current_scene, :class_name => "Scene", :foreign_key => "current_scene_id", :optional => true)

  has_many(:members, :class_name => "Member", :foreign_key => "campaign_id", :dependent => :destroy)
  has_many(:scenes, :class_name => "Scene", :foreign_key => "campaign_id", :dependent => :destroy)
  has_many(:messages, :class_name => "Message", :foreign_key => "campaign_id", :dependent => :destroy)

  # Indirect: the users seated in this campaign, and every clue across all its scenes
  has_many(:players, :through => :members, :source => :user)
  has_many(:clues, :through => :scenes, :source => :clues)

  validates(:title, { :presence => true })
  validates(:status, { :inclusion => { :in => ["planning", "in_play", "finished"] } })
  validates(:invite_code, { :presence => true, :uniqueness => { :case_sensitive => false } })
  validate(:current_scene_belongs_to_this_campaign)
  validate(:keeper_cannot_change, { :on => :update })

  before_validation(:set_defaults, { :on => :create })

  # keeper_id is the one source of truth for who runs the campaign;
  # their Keeper seat is created automatically.
  after_create(:create_keeper_seat)

  # Six letters/digits, skipping look-alikes (0/O, 1/I/L)
  def self.generate_invite_code
    alphabet = "ABCDEFGHJKMNPQRSTUVWXYZ23456789".chars

    loop do
      code = Array.new(6) { alphabet.sample }.join
      if Campaign.where({ :invite_code => code }).none?
        return code
      end
    end
  end

  def keeper_seat
    return self.members.where({ :role => "keeper" }).first
  end

  def investigators
    return self.members.where({ :role => "investigator" })
  end

  private

  def current_scene_belongs_to_this_campaign
    if self.current_scene.present? && self.current_scene.campaign_id != self.id
      self.errors.add(:current_scene, "must be a scene in this campaign")
    end
  end

  def keeper_cannot_change
    if self.keeper_id_changed?
      self.errors.add(:keeper, "can't be changed after the campaign is created")
    end
  end

  def set_defaults
    if self.status.blank?
      self.status = "planning"
    end

    if self.invite_code.blank?
      self.invite_code = Campaign.generate_invite_code
    end
  end

  def create_keeper_seat
    self.members.create!({ :user => self.keeper, :role => "keeper", :character_name => self.keeper.display_name.presence || "Keeper" })
  end
end
