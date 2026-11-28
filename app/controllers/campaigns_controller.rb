class CampaignsController < ApplicationController
  before_action(:load_campaign_for_members, { :only => [:show, :clue_log] })
  before_action(:load_campaign_for_keeper, { :only => [:update, :destroy] })

  def index
    # Only campaigns I run or have joined (the keeper has a seat too)
    @my_seats = @current_user.members.includes({ :campaign => :current_scene }).order({ :created_at => :desc })

    render({ :template => "campaign_templates/index" })
  end

  def show
    @my_seat = @the_campaign.members.where({ :user_id => @current_user.id }).first
    @is_keeper = @the_campaign.keeper_id == @current_user.id
    @seats = @the_campaign.members.includes(:user, { :avatar_attachment => :blob }).order({ :role => :desc, :created_at => :asc })
    @scenes = @the_campaign.scenes.order({ :created_at => :asc })
    @clue_panel = clue_panel_for(@my_seat)
    @messages = Message.recent_for(@the_campaign)

    render({ :template => "campaign_templates/show" })
  end

  def clue_log
    @my_seat = @the_campaign.members.where({ :user_id => @current_user.id }).first
    @is_keeper = @my_seat.keeper?
    @clue_panel = clue_panel_for(@my_seat)

    render({ :template => "campaign_templates/clue_log" })
  end

  def create
    the_campaign = Campaign.new
    the_campaign.title = params.fetch("title_param")
    the_campaign.description = params.fetch("description_param")
    # Whoever creates the campaign is its Keeper; status and invite code get defaults
    the_campaign.keeper_id = @current_user.id

    if the_campaign.valid?
      the_campaign.save
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "Campaign created. Share the invite code #{the_campaign.invite_code} with your players." })
    else
      redirect_to("/campaigns", { :alert => the_campaign.errors.full_messages.to_sentence })
    end
  end

  def update
    the_campaign = @the_campaign

    the_campaign.title = params.fetch("title_param")
    the_campaign.description = params.fetch("description_param")
    the_campaign.status = params.fetch("status_param")
    the_campaign.current_scene_id = params.fetch("current_scene_id_param").presence

    if the_campaign.valid?
      the_campaign.save
      broadcast_table_change(the_campaign)
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "Campaign updated successfully." } )
    else
      redirect_to("/campaigns/#{the_campaign.id}", { :alert => the_campaign.errors.full_messages.to_sentence })
    end
  end

  def destroy
    @the_campaign.destroy

    redirect_to("/campaigns", { :notice => "Campaign deleted successfully." } )
  end

  private

  def clue_panel_for(seat)
    if seat.keeper?
      return seat.campaign.clues.includes(:scene, { :clue_reveals => :member }).order({ :created_at => :asc })
    else
      return seat.clue_reveals.includes({ :clue => :scene }).order({ :created_at => :desc })
    end
  end

  # Anyone with a seat (Keeper or investigator) may view the campaign
  def load_campaign_for_members
    @the_campaign = Campaign.where({ :id => params.fetch("path_id") }).first

    if @the_campaign == nil || @the_campaign.members.where({ :user_id => @current_user.id }).none?
      redirect_to("/campaigns", { :alert => "You're not part of that campaign." })
    end
  end

  # Only the Keeper may change or delete the campaign
  def load_campaign_for_keeper
    @the_campaign = Campaign.where({ :id => params.fetch("path_id") }).first

    if @the_campaign == nil || @the_campaign.keeper_id != @current_user.id
      redirect_to("/campaigns", { :alert => "Only the Keeper can change that campaign." })
    end
  end
end
