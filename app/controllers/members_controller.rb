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

    existing_seat = seat_in(the_campaign)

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
      Message.post_system(the_campaign, "#{the_member.character_name} joined the table.")
      broadcast_table_change(the_campaign)
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "Welcome to #{the_campaign.title}, #{the_member.character_name}." })
    else
      redirect_to("/join", { :alert => the_member.errors.full_messages.to_sentence })
    end
  end

  # A player renames their own investigator
  def update
    the_member = Member.where({ :id => params.fetch("path_id") }).first

    if the_member == nil || the_member.user_id != @current_user.id
      deny_access("You can only edit your own seat.")
      return
    end

    if !the_member.keeper?
      the_member.character_name = params.fetch("character_name_param", the_member.character_name)
    end

    if params.fetch("remove_avatar_param", "0") == "1"
      the_member.avatar.purge_later
    elsif params[:avatar_param].present?
      the_member.avatar.attach(params.fetch("avatar_param"))
    end

    if the_member.valid?
      the_member.save
      broadcast_table_change(the_member.campaign)
      redirect_to("/campaigns/#{the_member.campaign_id}", { :notice => "Seat updated." })
    else
      redirect_to("/campaigns/#{the_member.campaign_id}", { :alert => the_member.errors.full_messages.to_sentence })
    end
  end

  # A player leaves, or the Keeper removes a player. The Keeper's own seat can't be removed.
  def destroy
    the_member = Member.where({ :id => params.fetch("path_id") }).first
    the_campaign = the_member&.campaign

    allowed = the_member != nil && !the_member.keeper? &&
      (the_member.user_id == @current_user.id || the_campaign.keeper_id == @current_user.id)

    if !allowed
      deny_access("You can't remove that seat.")
      return
    end

    the_member.destroy
    Message.post_system(the_campaign, "#{the_member.character_name} left the table.")
    broadcast_table_change(the_campaign)

    if the_member.user_id == @current_user.id
      redirect_to("/campaigns", { :notice => "You left #{the_campaign.title}." })
    else
      redirect_to("/campaigns/#{the_campaign.id}", { :notice => "#{the_member.character_name} left the table." })
    end
  end
end
