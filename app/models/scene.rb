# == Schema Information
#
# Table name: scenes
#
#  id          :bigint           not null, primary key
#  description :text
#  map_drawing :jsonb
#  map_image   :string
#  title       :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  campaign_id :integer
#
class Scene < ApplicationRecord
  include ImageUpload

  # A map can be an uploaded file or a link (map_image). The upload wins if both exist.
  has_one_attached(:map_upload)
  validates_image_upload(:map_upload)

  has_many(:tokens, :class_name => "Token", :foreign_key => "scene_id", :dependent => :destroy)

  belongs_to(:campaign, :class_name => "Campaign", :foreign_key => "campaign_id", :required => true)

  has_many(:clues, :class_name => "Clue", :foreign_key => "scene_id", :dependent => :destroy)

  # If this scene is some campaign's current scene, clear that pointer when the scene is deleted
  has_many(:campaigns_showing, :class_name => "Campaign", :foreign_key => "current_scene_id", :dependent => :nullify)

  validates(:title, { :presence => true })
end
