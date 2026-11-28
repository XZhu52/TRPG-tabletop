# == Schema Information
#
# Table name: users
#
#  id              :bigint           not null, primary key
#  display_name    :string
#  email           :string
#  password_digest :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
class User < ApplicationRecord
  validates :email, :uniqueness => { :case_sensitive => false }
  validates :email, :presence => true
  validates :display_name, :presence => true
  has_secure_password

  # Campaigns this user runs as Keeper
  has_many(:kept_campaigns, :class_name => "Campaign", :foreign_key => "keeper_id", :dependent => :destroy)

  # This user's seats (one per campaign they play in)
  has_many(:members, :class_name => "Member", :foreign_key => "user_id", :dependent => :destroy)

  # Every campaign this user has joined, through their seats
  has_many(:joined_campaigns, :through => :members, :source => :campaign)
end
