class TokensController < ApplicationController
  # Place or move a token on a scene map. Players move their own; the Keeper moves anyone's.
  # Sent with fetch from the map; answers with JSON.
  def move
    the_scene, the_member = load_scene_and_member
    if the_scene == nil
      return
    end

    the_token = Token.where({ :scene_id => the_scene.id, :member_id => the_member.id }).first_or_initialize
    the_token.x_percent = params.fetch("x_percent")
    the_token.y_percent = params.fetch("y_percent")

    if the_token.valid?
      the_token.save
      broadcast_token(the_scene, the_member, the_token)
      render({ :json => { :ok => true } })
    else
      render({ :json => { :ok => false, :error => the_token.errors.full_messages.to_sentence }, :status => :unprocessable_entity })
    end
  end

  # Take a token off the map (back to the tray)
  def remove
    the_scene, the_member = load_scene_and_member
    if the_scene == nil
      return
    end

    Token.where({ :scene_id => the_scene.id, :member_id => the_member.id }).destroy_all
    broadcast_token(the_scene, the_member, nil)
    render({ :json => { :ok => true } })
  end

  private

  def load_scene_and_member
    the_scene = Scene.where({ :id => params.fetch("scene_id") }).first
    my_seat = seat_in(the_scene&.campaign)
    the_member = Member.where({ :id => params.fetch("member_id"), :campaign_id => the_scene&.campaign_id, :role => "investigator" }).first

    allowed = my_seat != nil && the_member != nil && (my_seat.keeper? || my_seat.id == the_member.id)

    if !allowed
      render({ :json => { :ok => false, :error => "You can only move your own token." }, :status => :forbidden })
      return [nil, nil]
    end

    return [the_scene, the_member]
  end

  def broadcast_token(the_scene, the_member, the_token)
    Turbo::StreamsChannel.broadcast_action_to(
      "campaign_#{the_scene.campaign_id}",
      :action => "token_move",
      :target => "token_#{the_member.id}",
      :attributes => {
        "data-scene-id" => the_scene.id.to_s,
        "data-member-id" => the_member.id.to_s,
        "data-x" => the_token&.x_percent.to_s,
        "data-y" => the_token&.y_percent.to_s,
        "data-removed" => (the_token == nil).to_s,
      }
    )
  end
end
