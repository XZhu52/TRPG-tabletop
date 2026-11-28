# == Schema Information
#
# Table name: dice_rolls
#
#  id           :bigint           not null, primary key
#  breakdown    :string
#  expression   :string
#  outcome      :string
#  skill_name   :string
#  target_value :integer
#  total        :integer
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  message_id   :integer
#
# Indexes
#
#  index_dice_rolls_on_message_id  (message_id) UNIQUE
#
class DiceRoll < ApplicationRecord
  OUTCOMES = {
    "critical" => "Critical Success",
    "extreme" => "Extreme Success",
    "hard" => "Hard Success",
    "regular" => "Regular Success",
    "failure" => "Failure",
    "fumble" => "Fumble",
  }

  belongs_to(:message, :class_name => "Message", :foreign_key => "message_id", :required => true)

  validates(:expression, { :presence => true })
  validates(:total, { :presence => true })
  validates(:message_id, { :uniqueness => true })
  validates(:outcome, { :inclusion => { :in => OUTCOMES.keys }, :allow_nil => true })

  def outcome_label
    return OUTCOMES[self.outcome]
  end

  def success?
    return ["critical", "extreme", "hard", "regular"].include?(self.outcome)
  end
end
