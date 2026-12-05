class MessagesController < ApplicationController
  # Post a chat line or a dice command. The chat panel sends this with fetch (JSON back);
  # without JavaScript it's an ordinary form post that redirects back.
  def create
    the_campaign = Campaign.where({ :id => params.fetch("campaign_id") }).first
    my_seat = seat_in(the_campaign)

    if my_seat == nil
      respond_with_error("You're not part of that campaign.", "/campaigns")
      return
    end

    body = params.fetch("body_param", "").strip

    if body.empty?
      respond_with_error("Write something first.", return_path(the_campaign))
      return
    end

    the_message = Message.new
    the_message.campaign_id = the_campaign.id
    the_message.member_id = my_seat.id

    if DiceRoller.command?(body)
      begin
        result = DiceRoller.new(stats: my_seat.keeper? ? {} : my_seat.stat_values).roll(body)
      rescue DiceRoller::Error => error
        respond_with_error(error.message, return_path(the_campaign))
        return
      end

      the_message.kind = "roll"
      the_message.body = "#{the_message.speaker_name} #{result.summary}"
    else
      the_message.kind = my_seat.keeper? ? "narration" : "speech"
      the_message.body = body
    end

    if !the_message.valid?
      respond_with_error(the_message.errors.full_messages.to_sentence, return_path(the_campaign))
      return
    end

    Message.transaction do
      the_message.save!

      if result != nil
        DiceRoll.create!({
          :message_id => the_message.id,
          :expression => result.expression,
          :skill_name => result.skill_name,
          :target_value => result.target_value,
          :total => result.total,
          :breakdown => result.breakdown,
          :outcome => result.outcome,
        })
      end
    end

    Message.broadcast_to_table(the_message)

    # A Sanity check against the character sheet lowers the sheet's SAN
    if result&.san_from_sheet && result.new_san != my_seat.san
      my_seat.update({ :san => result.new_san })
      # The roller's own page didn't reload, so it needs the refresh too
      broadcast_table_change(the_campaign, skip_actor: false)
    end

    if wants_json?
      render({ :json => { :ok => true, :id => the_message.id }, :status => :created })
    else
      redirect_to(return_path(the_campaign))
    end
  end

  private

  def wants_json?
    return request.headers["Accept"].to_s.include?("application/json")
  end

  def return_path(the_campaign)
    path = params.fetch("return_to", "")

    if path.start_with?("/") && !path.start_with?("//")
      return path
    else
      return "/campaigns/#{the_campaign.id}"
    end
  end

  def respond_with_error(message, fallback_path)
    if wants_json?
      render({ :json => { :ok => false, :error => message }, :status => :unprocessable_entity })
    else
      redirect_to(fallback_path, { :alert => message })
    end
  end
end
