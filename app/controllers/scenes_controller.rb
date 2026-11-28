class ScenesController < ApplicationController
  def index
    matching_scenes = Scene.all

    @list_of_scenes = matching_scenes.order({ :created_at => :desc })

    render({ :template => "scene_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_scenes = Scene.where({ :id => the_id })

    @the_scene = matching_scenes.at(0)

    render({ :template => "scene_templates/show" })
  end

  def create
    the_scene = Scene.new
    the_scene.campaign_id = params.fetch("campaign_id_param")
    the_scene.title = params.fetch("title_param")
    the_scene.description = params.fetch("description_param")
    the_scene.map_image = params.fetch("map_image_param")

    if the_scene.valid?
      the_scene.save
      redirect_to("/scenes", { :notice => "Scene created successfully." })
    else
      redirect_to("/scenes", { :alert => the_scene.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_scene = Scene.where({ :id => the_id }).at(0)

    the_scene.campaign_id = params.fetch("campaign_id_param")
    the_scene.title = params.fetch("title_param")
    the_scene.description = params.fetch("description_param")
    the_scene.map_image = params.fetch("map_image_param")

    if the_scene.valid?
      the_scene.save
      redirect_to("/scenes/#{the_scene.id}", { :notice => "Scene updated successfully." } )
    else
      redirect_to("/scenes/#{the_scene.id}", { :alert => the_scene.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_scene = Scene.where({ :id => the_id }).at(0)

    the_scene.destroy

    redirect_to("/scenes", { :notice => "Scene deleted successfully." } )
  end
end
