# Parses and rolls chat dice commands. Rolls happen on the server so nobody can fake a result.
#
#   .r 1d100            any dice expression: 3d6+2, 2d10-1, d20, 1d4+1d6
#   .r 3d6 Damage       optional label after the expression
#   .rc Spot Hidden 60  percentile skill check against a target value
#   .rc 45              same, without a skill name
#   .rc DEX             a characteristic, using the value on your character sheet
#   .sc 1/1d6 55        Sanity check: d100 vs current SAN; loss on success / failure
#   .sc 1/1d6           same, using (and lowering) the SAN on your character sheet
#
# DiceRoller.new.roll(".rc Spot Hidden 60") returns a Result, or raises DiceRoller::Error.
class DiceRoller
  class Error < StandardError; end

  Result = Struct.new(:expression, :skill_name, :target_value, :total, :breakdown, :outcome, :summary, :new_san, :san_from_sheet, keyword_init: true)

  STAT_NAMES = { "str" => "STR", "con" => "CON", "siz" => "SIZ", "dex" => "DEX", "app" => "APP", "int" => "INT", "pow" => "POW", "edu" => "EDU", "luck" => "Luck", "san" => "SAN" }

  MAX_DICE = 100
  MAX_SIDES = 1000

  # stats: values from the roller's character sheet, e.g. { "dex" => 55, "san" => 62 }
  def initialize(random: Random.new, stats: {})
    @random = random
    @stats = stats.to_h.transform_keys(&:to_s)
  end

  def self.command?(text)
    return text.to_s.strip.match?(/\A\.(r|rc|sc)\b/i)
  end

  def roll(text)
    command = text.to_s.strip

    case command
    when /\A\.rc\s+(.+)\z/i
      return skill_check(Regexp.last_match(1))
    when /\A\.sc\s+(.+)\z/i
      return sanity_check(Regexp.last_match(1))
    when /\A\.r\s+(.+)\z/i
      return plain_roll(Regexp.last_match(1))
    when /\A\.(r|rc|sc)\z/i
      raise Error, usage
    else
      raise Error, "Unknown command. #{usage}"
    end
  end

  def usage
    return "Try .r 1d100, .rc Spot Hidden 60, .rc DEX, or .sc 1/1d6."
  end

  private

  # ---------------------------------------------------------------- .r
  def plain_roll(argument)
    expression, label = argument.split(/\s+/, 2)
    total, breakdown = evaluate(expression)

    summary = "rolls #{expression.downcase}#{" (#{label})" if label.present?}: #{breakdown} = #{total}"
    return Result.new({ :expression => expression.downcase, :skill_name => label, :total => total, :breakdown => breakdown, :summary => summary })
  end

  # ---------------------------------------------------------------- .rc
  def skill_check(argument)
    match = argument.strip.match(/\A(?<skill>.*?)\s*(?<target>\d{1,3})\z/)
    stat_key = argument.strip.downcase

    if match == nil && STAT_NAMES.key?(stat_key)
      if @stats[stat_key].nil?
        raise Error, "Your character sheet has no #{STAT_NAMES[stat_key]} yet. Fill it in, or give a number: .rc #{STAT_NAMES[stat_key]} 50."
      end
      match = { :skill => STAT_NAMES[stat_key], :target => @stats[stat_key].to_s }
    elsif match == nil
      raise Error, "Give a target value, like .rc Spot Hidden 60 (or a characteristic on your sheet, like .rc DEX)."
    end

    target = match[:target].to_i
    if target < 1 || target > 100
      raise Error, "The target value must be between 1 and 100."
    end

    skill = match[:skill].strip.presence
    rolled = d100
    outcome = DiceRoller.outcome_for(rolled, target)

    summary = "rolls #{skill || "a check"} (#{target}): #{rolled} — #{DiceRoll::OUTCOMES.fetch(outcome)}"
    return Result.new({ :expression => "1d100", :skill_name => skill, :target_value => target, :total => rolled, :breakdown => rolled.to_s, :outcome => outcome, :summary => summary })
  end

  # ---------------------------------------------------------------- .sc
  def sanity_check(argument)
    match = argument.strip.match(%r{\A(?<pass>[^/\s]+)/(?<fail>[^/\s]+)(?:\s+(?<san>\d{1,2}))?\z})
    if match == nil
      raise Error, "Write it as .sc 1/1d6 (loss on success / loss on failure), optionally followed by current SAN."
    end

    from_sheet = match[:san].nil?
    if from_sheet && @stats["san"].nil?
      raise Error, "Your character sheet has no SAN yet. Fill it in, or give it: .sc 1/1d6 55."
    end

    san = from_sheet ? @stats["san"].to_i : match[:san].to_i
    rolled = d100
    outcome = DiceRoller.outcome_for(rolled, [san, 1].max)
    passed = ["critical", "extreme", "hard", "regular"].include?(outcome)

    loss_expression = passed ? match[:pass] : match[:fail]
    loss, loss_breakdown = evaluate(loss_expression)
    new_san = [san - loss, 0].max

    loss_text =
      if loss_expression.match?(/\A\d+\z/)
        loss.to_s
      elsif loss_breakdown == loss.to_s
        "#{loss_expression.downcase} = #{loss}"
      else
        "#{loss_expression.downcase} (#{loss_breakdown}) = #{loss}"
      end

    summary = "makes a Sanity check (#{san}): #{rolled} — #{passed ? "Success" : "Failure"}, loses #{loss_text} SAN (#{san} → #{new_san})"
    return Result.new({ :expression => "1d100", :skill_name => "Sanity", :target_value => san, :total => rolled, :breakdown => "#{rolled}; loss #{loss_breakdown} = #{loss}", :outcome => outcome, :summary => summary, :new_san => new_san, :san_from_sheet => from_sheet })
  end

  # Call of Cthulhu 7th edition success levels
  def self.outcome_for(rolled, target)
    if rolled == 1
      return "critical"
    elsif rolled == 100 || (target < 50 && rolled >= 96)
      return "fumble"
    elsif rolled <= target / 5
      return "extreme"
    elsif rolled <= target / 2
      return "hard"
    elsif rolled <= target
      return "regular"
    else
      return "failure"
    end
  end

  def d100
    return @random.rand(1..100)
  end

  # "3d6+2" -> [total, "4+1+6+2"]
  def evaluate(expression)
    tokens = expression.to_s.downcase.delete(" ").scan(/[+-]?[^+-]+/)
    if tokens.empty? || tokens.join != expression.to_s.downcase.delete(" ")
      raise Error, "I can't read \"#{expression}\". #{usage}"
    end

    total = 0
    parts = []

    tokens.each do |token|
      sign = token.start_with?("-") ? -1 : 1
      term = token.sub(/\A[+-]/, "")

      if (dice = term.match(/\A(\d*)d(\d+)\z/))
        count = dice[1].empty? ? 1 : dice[1].to_i
        sides = dice[2].to_i

        if count < 1 || count > MAX_DICE || sides < 2 || sides > MAX_SIDES
          raise Error, "Keep it to at most #{MAX_DICE} dice with 2 to #{MAX_SIDES} sides."
        end

        rolls = Array.new(count) { @random.rand(1..sides) }
        total += sign * rolls.sum
        parts << "#{"-" if sign < 0}#{count > 1 ? "(#{rolls.join("+")})" : rolls.first}"
      elsif term.match?(/\A\d+\z/)
        total += sign * term.to_i
        parts << "#{sign < 0 ? "-" : ""}#{term}"
      else
        raise Error, "I can't read \"#{expression}\". #{usage}"
      end
    end

    breakdown = parts.join("+").gsub("+-", "-")
    return [total, breakdown]
  end
end
