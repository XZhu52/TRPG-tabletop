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

end
