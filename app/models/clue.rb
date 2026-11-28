# == Schema Information
#
# Table name: clues
#
#  id          :bigint           not null, primary key
#  description :text
#  image       :string
#  title       :string
#  x_percent   :decimal(, )
#  y_percent   :decimal(, )
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  scene_id    :integer
#
class Clue < ApplicationRecord
  include ImageUpload

  # A handout image can be an uploaded file or a link (image). The upload wins if both exist.
  has_one_attached(:image_upload)
  validates_image_upload(:image_upload)

  belongs_to(:scene, :class_name => "Scene", :foreign_key => "scene_id", :required => true)

  has_many(:clue_reveals, :class_name => "ClueReveal", :foreign_key => "clue_id", :dependent => :destroy)

  # Which members can see this clue
  has_many(:revealed_to_members, :through => :clue_reveals, :source => :member)

  validates(:title, { :presence => true })

  def revealed_to?(member)
    return self.clue_reveals.any? { |a_reveal| a_reveal.member_id == member.id }
  end
  validates(:x_percent, { :presence => true, :numericality => { :greater_than_or_equal_to => 0, :less_than_or_equal_to => 100 } })
  validates(:y_percent, { :presence => true, :numericality => { :greater_than_or_equal_to => 0, :less_than_or_equal_to => 100 } })
end
