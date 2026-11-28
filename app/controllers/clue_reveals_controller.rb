class ClueRevealsController < ApplicationController
  def index
    matching_clue_reveals = ClueReveal.all

    @list_of_clue_reveals = matching_clue_reveals.order({ :created_at => :desc })

    render({ :template => "clue_reveal_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_clue_reveals = ClueReveal.where({ :id => the_id })

    @the_clue_reveal = matching_clue_reveals.at(0)

    render({ :template => "clue_reveal_templates/show" })
  end

  def create
    the_clue_reveal = ClueReveal.new
    the_clue_reveal.clue_id = params.fetch("clue_id_param")
    the_clue_reveal.member_id = params.fetch("member_id_param")

    if the_clue_reveal.valid?
      the_clue_reveal.save
      redirect_to("/clue_reveals", { :notice => "Clue reveal created successfully." })
    else
      redirect_to("/clue_reveals", { :alert => the_clue_reveal.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_clue_reveal = ClueReveal.where({ :id => the_id }).at(0)

    the_clue_reveal.clue_id = params.fetch("clue_id_param")
    the_clue_reveal.member_id = params.fetch("member_id_param")

    if the_clue_reveal.valid?
      the_clue_reveal.save
      redirect_to("/clue_reveals/#{the_clue_reveal.id}", { :notice => "Clue reveal updated successfully." } )
    else
      redirect_to("/clue_reveals/#{the_clue_reveal.id}", { :alert => the_clue_reveal.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_clue_reveal = ClueReveal.where({ :id => the_id }).at(0)

    the_clue_reveal.destroy

    redirect_to("/clue_reveals", { :notice => "Clue reveal deleted successfully." } )
  end
end
