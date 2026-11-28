# == Schema Information
#
# Table name: messages
#
#  id          :bigint           not null, primary key
#  body        :text
#  kind        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  campaign_id :integer
#  member_id   :integer
#
# Indexes
#
#  index_messages_on_campaign_id_and_created_at  (campaign_id,created_at)
#
class Message < ApplicationRecord
  KINDS = ["speech", "narration", "roll", "system"]

  belongs_to(:campaign, :class_name => "Campaign", :foreign_key => "campaign_id", :required => true)
  # Optional so the chat history survives when a player leaves
  belongs_to(:member, :class_name => "Member", :foreign_key => "member_id", :optional => true)

  has_one(:dice_roll, :class_name => "DiceRoll", :foreign_key => "message_id", :dependent => :destroy)

  validates(:body, { :presence => true, :length => { :maximum => 2000 } })
  validates(:kind, { :inclusion => { :in => KINDS } })
  validate(:member_belongs_to_campaign)

  # Append this message to every open chat panel in the campaign
  def self.broadcast_to_table(the_message)
    Turbo::StreamsChannel.broadcast_append_to(
      "campaign_#{the_message.campaign_id}",
      :target => "chat-messages",
      :partial => "messages/message",
      :locals => { :message => the_message }
    )
  end

  # A line from the table itself, e.g. "Harvey Walters joined the table."
  def self.post_system(campaign, text)
    the_message = Message.create({ :campaign_id => campaign.id, :kind => "system", :body => text })

    if the_message.persisted?
      Message.broadcast_to_table(the_message)
    end

    return the_message
  end

  def self.recent_for(campaign, count = 60)
    return campaign.messages.includes(:dice_roll, { :member => [:user, { :avatar_attachment => :blob }] }).order({ :created_at => :desc }).limit(count).to_a.reverse
  end

  def speaker_name
    if self.member == nil
      return "Someone who left"
    elsif self.member.keeper?
      return "Keeper"
    else
      return self.member.character_name
    end
  end

  private

  def member_belongs_to_campaign
    if self.member.present? && self.member.campaign_id != self.campaign_id
      self.errors.add(:member, "must be seated in this campaign")
    end
  end
end
