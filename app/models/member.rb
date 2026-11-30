# == Schema Information
#
# Table name: members
#
#  id             :bigint           not null, primary key
#  age            :integer
#  app            :integer
#  bio            :text
#  character_name :string
#  con            :integer
#  dex            :integer
#  edu            :integer
#  hp             :integer
#  hp_max         :integer
#  int            :integer
#  luck           :integer
#  mp             :integer
#  occupation     :string
#  pow            :integer
#  role           :string
#  san            :integer
#  siz            :integer
#  str            :integer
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

  # ---------------------------------------------------------------- Character sheet
  CHARACTERISTICS = { "str" => "STR", "con" => "CON", "siz" => "SIZ", "dex" => "DEX", "app" => "APP", "int" => "INT", "pow" => "POW", "edu" => "EDU" }
  STATUS = { "san" => "SAN", "hp" => "HP", "mp" => "MP", "luck" => "Luck" }
  SHEET_FIELDS = ["occupation", "age", "bio", "hp_max"] + CHARACTERISTICS.keys + STATUS.keys

  CHARACTERISTICS.each_key do |stat|
    validates(stat, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 1, :less_than_or_equal_to => 200 }, :allow_nil => true })
  end
  validates(:san, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 0, :less_than_or_equal_to => 99 }, :allow_nil => true })
  validates(:luck, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 0, :less_than_or_equal_to => 99 }, :allow_nil => true })
  validates(:mp, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 0, :less_than_or_equal_to => 99 }, :allow_nil => true })
  validates(:hp_max, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 1, :less_than_or_equal_to => 99 }, :allow_nil => true })
  validates(:hp, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 0, :less_than_or_equal_to => 99 }, :allow_nil => true })
  validates(:age, { :numericality => { :only_integer => true, :greater_than_or_equal_to => 1, :less_than_or_equal_to => 150 }, :allow_nil => true })
  validates(:occupation, { :length => { :maximum => 60 } })
  validates(:bio, { :length => { :maximum => 4000 } })
  validate(:hp_within_max)

  # Fill derived values the way Call of Cthulhu 7th edition does, when left blank
  before_validation(:fill_derived_stats)

  # "SAN62 HP13/13 DEX55" — shown next to every chat line, always current
  def status_line
    parts = []
    parts << "SAN#{self.san}" if self.san
    parts << "HP#{self.hp}/#{self.hp_max}" if self.hp && self.hp_max
    parts << "HP#{self.hp}" if self.hp && !self.hp_max
    parts << "DEX#{self.dex}" if self.dex
    return parts.join(" ")
  end

  def wounded?
    return self.hp && self.hp_max && self.hp <= self.hp_max / 2
  end

  # Values a dice command can use, keyed by lowercase stat name ("dex", "san", "luck"...)
  def stat_values
    values = {}
    (CHARACTERISTICS.keys + ["san", "luck"]).each do |stat|
      values[stat] = self.public_send(stat) if self.public_send(stat)
    end
    return values
  end

  def editable_by?(user)
    return user != nil && (self.user_id == user.id || self.campaign.keeper_id == user.id)
  end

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

  def fill_derived_stats
    if self.keeper?
      return
    end

    if self.hp_max.nil? && self.con && self.siz
      self.hp_max = (self.con + self.siz) / 10
    end
    self.hp = self.hp_max if self.hp.nil? && self.hp_max
    self.mp = self.pow / 5 if self.mp.nil? && self.pow
    self.san = [self.pow, 99].min if self.san.nil? && self.pow
  end

  def hp_within_max
    if self.hp && self.hp_max && self.hp > self.hp_max
      self.errors.add(:hp, "can't be more than max HP (#{self.hp_max})")
    end
  end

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
