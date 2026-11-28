class CluesController < ApplicationController
  before_action(:load_clue_for_keeper, { :only => [:update, :destroy, :reveal] })

  def create
    the_scene = Scene.where({ :id => params.fetch("scene_id") }).first

    if the_scene == nil || the_scene.campaign.keeper_id != @current_user.id
      deny_access("Only the Keeper can place clues.")
      return
    end

    the_clue = Clue.new
    the_clue.scene_id = the_scene.id
    assign_fields(the_clue)

    if the_clue.valid?
      the_clue.save

      if params.fetch("reveal_to_all_param", "0") == "1"
        sync_reveals(the_clue, the_scene.campaign.investigators.pluck(:id))
      end

      broadcast_table_change(the_scene.campaign)

      redirect_to("/scenes/#{the_scene.id}?clue=#{the_clue.id}", { :notice => "Clue placed." })
    else
      redirect_to("/scenes/#{the_scene.id}", { :alert => the_clue.errors.full_messages.to_sentence })
    end
  end

  def update
    assign_fields(@the_clue)

    if @the_clue.valid?
      @the_clue.save
      broadcast_table_change(@the_clue.scene.campaign)
      redirect_to("/scenes/#{@the_clue.scene_id}?clue=#{@the_clue.id}", { :notice => "Clue updated." })
    else
      redirect_to("/scenes/#{@the_clue.scene_id}?clue=#{@the_clue.id}", { :alert => @the_clue.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_scene_id = @the_clue.scene_id
    the_campaign = @the_clue.scene.campaign
    @the_clue.destroy
    broadcast_table_change(the_campaign)

    redirect_to("/scenes/#{the_scene_id}", { :notice => "Clue deleted." })
  end

  # Sets exactly who can see this clue.
  #   mode=all       -> every investigator
  #   mode=none      -> hide from everyone
  #   mode=selected  -> the checked member_ids
  def reveal
    investigator_ids = @the_clue.scene.campaign.investigators.pluck(:id)
    mode = params.fetch("mode", "selected")

    wanted_ids =
      if mode == "all"
        investigator_ids
      elsif mode == "none"
        []
      else
        params.fetch("member_ids", []).map(&:to_i) & investigator_ids
      end

    sync_reveals(@the_clue, wanted_ids)
    broadcast_table_change(@the_clue.scene.campaign)

    redirect_to("/scenes/#{@the_clue.scene_id}?clue=#{@the_clue.id}", { :notice => reveal_message(@the_clue, wanted_ids, investigator_ids) })
  end

  private

  def load_clue_for_keeper
    @the_clue = Clue.where({ :id => params.fetch("path_id") }).first

    if @the_clue == nil || @the_clue.scene.campaign.keeper_id != @current_user.id
      deny_access("Only the Keeper can change clues.")
    end
  end

  def assign_fields(the_clue)
    the_clue.title = params.fetch("title_param")
    the_clue.description = params.fetch("description_param", "")
    the_clue.image = params.fetch("image_param", "").strip.presence

    if params.fetch("remove_image_upload_param", "0") == "1"
      the_clue.image_upload.purge_later
    elsif params[:image_upload_param].present?
      the_clue.image_upload.attach(params.fetch("image_upload_param"))
    end
    the_clue.x_percent = params.fetch("x_percent_param")
    the_clue.y_percent = params.fetch("y_percent_param")
  end

  # Add missing reveals, remove ones no longer wanted
  def sync_reveals(the_clue, wanted_ids)
    current_ids = the_clue.clue_reveals.pluck(:member_id)

    (wanted_ids - current_ids).each do |member_id|
      ClueReveal.create({ :clue_id => the_clue.id, :member_id => member_id })
    end

    the_clue.clue_reveals.where({ :member_id => current_ids - wanted_ids }).destroy_all
  end

  def reveal_message(the_clue, wanted_ids, investigator_ids)
    if wanted_ids.empty?
      return "\"#{the_clue.title}\" is hidden from everyone."
    elsif wanted_ids.sort == investigator_ids.sort
      return "\"#{the_clue.title}\" is revealed to everyone."
    else
      names = Member.where({ :id => wanted_ids }).pluck(:character_name).to_sentence
      return "\"#{the_clue.title}\" is revealed to #{names}."
    end
  end
end
