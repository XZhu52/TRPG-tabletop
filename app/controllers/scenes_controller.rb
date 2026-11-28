class ScenesController < ApplicationController
  before_action(:load_scene_for_keeper, { :only => [:update, :make_current, :destroy] })

  def create
    the_campaign = Campaign.where({ :id => params.fetch("campaign_id") }).first

    if the_campaign == nil || the_campaign.keeper_id != @current_user.id
      deny_access("Only the Keeper can add scenes.")
      return
    end

    the_scene = Scene.new
    the_scene.campaign_id = the_campaign.id
    the_scene.title = params.fetch("title_param")
    the_scene.description = params.fetch("description_param", "")
    the_scene.map_image = params.fetch("map_image_param", "").strip.presence
    if params[:map_upload_param].present?
      the_scene.map_upload.attach(params.fetch("map_upload_param"))
    end

    if the_scene.valid?
      the_scene.save
      broadcast_table_change(the_campaign)
      redirect_to("/scenes/#{the_scene.id}", { :notice => "Scene added. Click the map to place clues." })
    else
      redirect_to("/campaigns/#{the_campaign.id}", { :alert => the_scene.errors.full_messages.to_sentence })
    end
  end

  def show
    @the_scene = Scene.where({ :id => params.fetch("path_id") }).first
    @the_campaign = @the_scene&.campaign
    @my_seat = seat_in(@the_campaign)

    if @my_seat == nil
      deny_access
      return
    end

    @is_keeper = @my_seat.keeper?
    @scenes = @the_campaign.scenes.order({ :created_at => :asc })

    @investigators_at_table = @the_campaign.investigators.includes({ :avatar_attachment => :blob }).order({ :created_at => :asc })
    @tokens_by_member = @the_scene.tokens.index_by(&:member_id)

    if @is_keeper
      @clues = @the_scene.clues.includes({ :clue_reveals => :member }, { :image_upload_attachment => :blob }).order({ :created_at => :asc })
      @investigators = @the_campaign.investigators.order({ :created_at => :asc })
    else
      @clues = @my_seat.revealed_clues.where({ :scene_id => @the_scene.id }).includes({ :image_upload_attachment => :blob }).order({ :created_at => :asc })
    end

    @selected_clue_id = params.fetch("clue", nil).to_i

    @clue_panel = clue_panel_for(@my_seat)
    @messages = Message.recent_for(@the_campaign)

    render({ :template => "scene_templates/show" })
  end

  def update
    @the_scene.title = params.fetch("title_param")
    @the_scene.description = params.fetch("description_param", "")
    @the_scene.map_image = params.fetch("map_image_param", "").strip.presence
    if params.fetch("remove_map_upload_param", "0") == "1"
      @the_scene.map_upload.purge_later
    elsif params[:map_upload_param].present?
      @the_scene.map_upload.attach(params.fetch("map_upload_param"))
    end

    if @the_scene.valid?
      @the_scene.save
      broadcast_table_change(@the_scene.campaign)
      redirect_to("/scenes/#{@the_scene.id}", { :notice => "Scene updated." })
    else
      redirect_to("/scenes/#{@the_scene.id}", { :alert => @the_scene.errors.full_messages.to_sentence })
    end
  end

  def make_current
    the_campaign = @the_scene.campaign
    the_campaign.current_scene_id = @the_scene.id
    the_campaign.save
    broadcast_table_change(the_campaign)

    return_to = params.fetch("return_to", "")
    if !return_to.start_with?("/") || return_to.start_with?("//")
      return_to = "/scenes/#{@the_scene.id}"
    end

    redirect_to(return_to, { :notice => "#{@the_scene.title} is now the current scene." })
  end

  def destroy
    the_campaign = @the_scene.campaign
    the_campaign_id = the_campaign.id
    @the_scene.destroy
    broadcast_table_change(the_campaign.reload)

    redirect_to("/campaigns/#{the_campaign_id}", { :notice => "Scene deleted." })
  end

  private

  def load_scene_for_keeper
    @the_scene = Scene.where({ :id => params.fetch("path_id") }).first

    if @the_scene == nil || @the_scene.campaign.keeper_id != @current_user.id
      deny_access("Only the Keeper can change scenes.")
    end
  end

  # Most recent clues this seat has (Keeper: every clue that has been revealed to anyone)
  def clue_panel_for(seat)
    if seat.keeper?
      return seat.campaign.clues.includes(:scene, { :clue_reveals => :member }).order({ :created_at => :asc })
    else
      return seat.clue_reveals.includes({ :clue => :scene }).order({ :created_at => :desc })
    end
  end
end
