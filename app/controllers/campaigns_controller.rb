class CampaignsController < ApplicationController
  def index
    # Only campaigns I run or have joined (the keeper has a seat too)
    @my_seats = @current_user.members.includes(:campaign).order({ :created_at => :desc })

    render({ :template => "campaign_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_campaigns = Campaign.where({ :id => the_id })

    @the_campaign = matching_campaigns.at(0)

    render({ :template => "campaign_templates/show" })
  end

  def create
    the_campaign = Campaign.new
    the_campaign.title = params.fetch("title_param")
    the_campaign.description = params.fetch("description_param")
    the_campaign.status = params.fetch("status_param")
    the_campaign.invite_code = params.fetch("invite_code_param")
    the_campaign.keeper_id = params.fetch("keeper_id_param")
    the_campaign.current_scene_id = params.fetch("current_scene_id_param")

    if the_campaign.valid?
      the_campaign.save
      redirect_to("/campaigns", { :notice => "Campaign created successfully." })
    else
      redirect_to("/campaigns", { :alert => the_campaign.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_campaign = Campaign.where({ :id => the_id }).at(0)

    the_campaign.title = params.fetch("title_param")
    the_campaign.description = params.fetch("description_param")
    the_campaign.status = params.fetch("status_param")
    the_campaign.invite_code = params.fetch("invite_code_param")
    the_campaign.keeper_id = params.fetch("keeper_id_param")
    the_campaign.current_scene_id = params.fetch("current_scene_id_param")

    if the_campaign.valid?
      the_campaign.save
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "Campaign updated successfully." } )
    else
      redirect_to("/campaigns/#{the_campaign.id}", { :alert => the_campaign.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_campaign = Campaign.where({ :id => the_id }).at(0)

    the_campaign.destroy

    redirect_to("/campaigns", { :notice => "Campaign deleted successfully." } )
  end
end
