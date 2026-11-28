# == Schema Information
#
# Table name: scenes
#
#  id          :bigint           not null, primary key
#  description :text
#  map_image   :string
#  title       :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  campaign_id :integer
#
class Scene < ApplicationRecord
  belongs_to(:campaign, :class_name => "Campaign", :foreign_key => "campaign_id", :required => true)

  has_many(:clues, :class_name => "Clue", :foreign_key => "scene_id", :dependent => :destroy)

  # If this scene is some campaign's current scene, clear that pointer when the scene is deleted
  has_many(:campaigns_showing, :class_name => "Campaign", :foreign_key => "current_scene_id", :dependent => :nullify)

  validates(:title, { :presence => true })
end
