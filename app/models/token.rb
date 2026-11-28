# == Schema Information
#
# Table name: tokens
#
#  id         :bigint           not null, primary key
#  x_percent  :decimal(, )
#  y_percent  :decimal(, )
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  member_id  :integer
#  scene_id   :integer
#
# Indexes
#
#  index_tokens_on_scene_id_and_member_id  (scene_id,member_id) UNIQUE
#
class Token < ApplicationRecord
  belongs_to(:scene, :class_name => "Scene", :foreign_key => "scene_id", :required => true)
  belongs_to(:member, :class_name => "Member", :foreign_key => "member_id", :required => true)

  validates(:x_percent, { :presence => true, :numericality => { :greater_than_or_equal_to => 0, :less_than_or_equal_to => 100 } })
  validates(:y_percent, { :presence => true, :numericality => { :greater_than_or_equal_to => 0, :less_than_or_equal_to => 100 } })
  validates(:member_id, { :uniqueness => { :scope => :scene_id, :message => "already has a token on this scene" } })
  validate(:member_is_in_the_scenes_campaign)

  private

  def member_is_in_the_scenes_campaign
    if self.scene.present? && self.member.present? && self.scene.campaign_id != self.member.campaign_id
      self.errors.add(:member, "must belong to the same campaign as the scene")
    end
  end
end
