class MembersController < ApplicationController
  def join_form
    render({ :template => "member_templates/join_form" })
  end

  def join
    the_code = params.fetch("invite_code_param").strip.upcase
    the_campaign = Campaign.where({ :invite_code => the_code }).first

    if the_campaign == nil
      redirect_to("/join", { :alert => "No campaign has the invite code \"#{the_code}\"." })
      return
    end

    existing_seat = the_campaign.members.where({ :user_id => @current_user.id }).first

    if existing_seat != nil
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "You're already in #{the_campaign.title}." })
      return
    end

    the_member = Member.new
    the_member.campaign_id = the_campaign.id
    the_member.user_id = @current_user.id
    the_member.character_name = params.fetch("character_name_param")
    the_member.role = "investigator"

    if the_member.valid?
      the_member.save
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "Welcome to #{the_campaign.title}, #{the_member.character_name}." })
    else
      redirect_to("/join", { :alert => the_member.errors.full_messages.to_sentence })
    end
  end

  def index
    matching_members = Member.all

    @list_of_members = matching_members.order({ :created_at => :desc })

    render({ :template => "member_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_members = Member.where({ :id => the_id })

    @the_member = matching_members.at(0)

    render({ :template => "member_templates/show" })
  end

  def create
    the_member = Member.new
    the_member.campaign_id = params.fetch("campaign_id_param")
    the_member.user_id = params.fetch("user_id_param")
    the_member.character_name = params.fetch("character_name_param")
    the_member.role = params.fetch("role_param")

    if the_member.valid?
      the_member.save
      redirect_to("/members", { :notice => "Member created successfully." })
    else
      redirect_to("/members", { :alert => the_member.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_member = Member.where({ :id => the_id }).at(0)

    the_member.campaign_id = params.fetch("campaign_id_param")
    the_member.user_id = params.fetch("user_id_param")
    the_member.character_name = params.fetch("character_name_param")
    the_member.role = params.fetch("role_param")

    if the_member.valid?
      the_member.save
      redirect_to("/members/#{the_member.id}", { :notice => "Member updated successfully." } )
    else
      redirect_to("/members/#{the_member.id}", { :alert => the_member.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_member = Member.where({ :id => the_id }).at(0)

    the_member.destroy

    redirect_to("/members", { :notice => "Member deleted successfully." } )
  end
end
