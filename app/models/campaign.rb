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

  # Indirect: the users seated in this campaign, and every clue across all its scenes
  has_many(:players, :through => :members, :source => :user)
  has_many(:clues, :through => :scenes, :source => :clues)

  validates(:title, { :presence => true })
  validates(:status, { :inclusion => { :in => ["planning", "in_play", "finished"] } })
  validates(:invite_code, { :presence => true, :uniqueness => { :case_sensitive => false } })
end
