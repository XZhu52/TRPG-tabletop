class CluesController < ApplicationController
  def index
    matching_clues = Clue.all

    @list_of_clues = matching_clues.order({ :created_at => :desc })

    render({ :template => "clue_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_clues = Clue.where({ :id => the_id })

    @the_clue = matching_clues.at(0)

    render({ :template => "clue_templates/show" })
  end

  def create
    the_clue = Clue.new
    the_clue.scene_id = params.fetch("scene_id_param")
    the_clue.title = params.fetch("title_param")
    the_clue.description = params.fetch("description_param")
    the_clue.image = params.fetch("image_param")
    the_clue.x_percent = params.fetch("x_percent_param")
    the_clue.y_percent = params.fetch("y_percent_param")

    if the_clue.valid?
      the_clue.save
      redirect_to("/clues", { :notice => "Clue created successfully." })
    else
      redirect_to("/clues", { :alert => the_clue.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_clue = Clue.where({ :id => the_id }).at(0)

    the_clue.scene_id = params.fetch("scene_id_param")
    the_clue.title = params.fetch("title_param")
    the_clue.description = params.fetch("description_param")
    the_clue.image = params.fetch("image_param")
    the_clue.x_percent = params.fetch("x_percent_param")
    the_clue.y_percent = params.fetch("y_percent_param")

    if the_clue.valid?
      the_clue.save
      redirect_to("/clues/#{the_clue.id}", { :notice => "Clue updated successfully." } )
    else
      redirect_to("/clues/#{the_clue.id}", { :alert => the_clue.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_clue = Clue.where({ :id => the_id }).at(0)

    the_clue.destroy

    redirect_to("/clues", { :notice => "Clue deleted successfully." } )
  end
end
