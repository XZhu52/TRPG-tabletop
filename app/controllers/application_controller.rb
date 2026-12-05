class ApplicationController < ActionController::Base
  before_action(:load_current_user)
  
  # Every page requires sign-in except the ones skipped in UserAuthenticationController
  before_action(:force_user_sign_in)
  
  def load_current_user
    the_id = session.fetch(:user_id, nil)
    
    @current_user = User.where({ :id => the_id }).first
  end
  
  def force_user_sign_in
    if @current_user == nil
      redirect_to("/user_sign_in", { :notice => "You have to sign in first." })
    end
  end

  private

  # The signed-in user's seat in a campaign, or nil if they haven't joined it
  def seat_in(campaign)
    if campaign == nil
      return nil
    end

    return campaign.members.where({ :user_id => @current_user.id }).first
  end

  def deny_access(message = "You're not part of that campaign.")
    redirect_to("/campaigns", { :alert => message })
  end

  # Tell every open page of this campaign that something changed.
  # Pages re-fetch themselves, so each person still sees only what they're allowed to see.
  # The person who made the change is skipped when they already get a redirect;
  # pass skip_actor: false for changes made without a page load (like a chat roll).
  def broadcast_table_change(campaign, skip_actor: true)
    Turbo::StreamsChannel.broadcast_action_to(
      "campaign_#{campaign.id}",
      :action => "live_refresh",
      :target => "live-main",
      :attributes => { "data-actor-id" => (skip_actor ? @current_user&.id.to_s : ""), "data-current-scene-id" => campaign.current_scene_id.to_s }
    )
  end

end
