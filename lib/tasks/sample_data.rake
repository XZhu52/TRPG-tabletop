desc "Fill the database tables with some sample data"
task({ :sample_data => :environment }) do
  if Rails.env.production? && ENV["SEED_DEMO_DATA"] != "true"
    abort("sample_data deletes every record, so in production it only runs with SEED_DEMO_DATA=true.")
  end

  puts "Deleting existing data..."

  # Delete in reverse dependency order so no row points at a deleted row
  # Uploads first: delete_all skips callbacks, and ids restart at 1 below, so leftover
  # attachments would otherwise reappear on new records that reuse an old id
  ActiveStorage::Attachment.delete_all
  ActiveStorage::Blob.find_each(&:purge)

  Token.delete_all
  DiceRoll.delete_all
  Message.delete_all
  ClueReveal.delete_all
  Clue.delete_all
  Campaign.update_all({ :current_scene_id => nil })
  Scene.delete_all
  Member.delete_all
  Campaign.delete_all
  User.delete_all

  # Start ids at 1 again so URLs like /campaigns/1 are predictable
  ["users", "campaigns", "members", "scenes", "clues", "clue_reveals", "messages", "dice_rolls", "tokens"].each do |table|
    ActiveRecord::Base.connection.reset_pk_sequence!(table)
  end

  placeholder_image = lambda do |label, size = "1200x800"|
    "https://placehold.co/#{size}/1f2933/e4e7eb?text=#{label.gsub(" ", "+")}"
  end

  # ---------------------------------------------------------------- Users
  # Everyone's password is "password"
  users = {}

  [
    ["alice@example.com", "Alice"],
    ["bob@example.com", "Bob"],
    ["carol@example.com", "Carol"],
    ["dave@example.com", "Dave"],
    ["erin@example.com", "Erin"],
  ].each do |email, display_name|
    users[display_name] = User.create!({ :email => email, :display_name => display_name, :password => "password", :password_confirmation => "password" })
  end

  # ---------------------------------------------------------------- Campaign 1: in play
  lantern = Campaign.create!({
    :title => "The Lantern Street Affair",
    :description => "Arkham, Massachusetts, October 1925. A night watchman at the new municipal power plant has vanished, and the only witness swears the street lamps on Lantern Street went out one by one, walking toward him.",
    :status => "in_play",
    :invite_code => "LANTERN",
    :keeper => users.fetch("Alice"),
  })
  # Alice's Keeper seat was created automatically by Campaign's after_create

  harvey = lantern.members.create!({ :user => users.fetch("Bob"), :character_name => "Harvey Walters", :role => "investigator" })
  rose = lantern.members.create!({ :user => users.fetch("Carol"), :character_name => "Rose Delacroix", :role => "investigator" })
  tom = lantern.members.create!({ :user => users.fetch("Dave"), :character_name => "Tom Brennan", :role => "investigator" })
  everyone = [harvey, rose, tom]

  # Character sheets (7th edition characteristics; HP, MP, and SAN derive from them)
  harvey.update!({ :occupation => "Journalist", :age => 34, :str => 45, :con => 60, :siz => 65, :dex => 55, :app => 60, :int => 75, :pow => 65, :edu => 70, :luck => 50, :san => 62,
    :bio => "A reporter for the Arkham Advertiser who still believes every mystery has a rational answer. He came to Lantern Street for a story about the new power plant and stayed for the missing watchman." })
  rose.update!({ :occupation => "Antiquarian", :age => 41, :str => 40, :con => 50, :siz => 55, :dex => 60, :app => 70, :int => 80, :pow => 55, :edu => 85, :luck => 45, :san => 51,
    :bio => "Runs a cramped bookshop near the river and buys estates no one else will touch. She recognized the lamp on the work order from an 1891 catalogue and hasn't slept well since." })
  tom.update!({ :occupation => "Electrician", :age => 27, :str => 70, :con => 75, :siz => 70, :dex => 65, :app => 45, :int => 55, :pow => 50, :edu => 50, :luck => 60, :san => 50, :hp => 11,
    :bio => "Wired half the street lamps on Lantern Street himself. He knows the circuits can't do what people say they've been doing, which is exactly why he's scared." })

  hotel = lantern.scenes.create!({
    :title => "Hotel Lobby",
    :description => "The Miskatonic Arms. Brass fixtures, a sleepy desk clerk, and a guest register nobody has bothered to lock away.",
    :map_image => "/sample/hotel-lobby.svg",
  })
  tea_house = lantern.scenes.create!({
    :title => "Tea House",
    :description => "A narrow tea house on Lantern Street. The owner keeps the shutters closed even at noon.",
    :map_image => "/sample/tea-house.svg",
  })
  plant = lantern.scenes.create!({
    :title => "Power Plant",
    :description => "The new municipal power plant hums on the river bank. A side door hangs open on one hinge.",
    :map_image => "/sample/power-plant.svg",
  })
  library = lantern.scenes.create!({
    :title => "Town Library",
    :description => "The reading room smells of dust and lamp oil. The newspaper archive is in the basement.",
    :map_image => "/sample/town-library.svg",
  })

  # [scene, title, description, image (or nil), x %, y %, revealed to]
  clue_rows = [
    [hotel, "Guest register", "The watchman, Samuel Pike, checked in on October 3rd and never checked out. Room 12 is still paid for.", nil, 22.5, 40.0, everyone],
    [hotel, "Torn train ticket", "Half of a Boston & Maine ticket to Kingsport, dated the night Pike disappeared.", placeholder_image.call("Train ticket", "600x300"), 70.0, 62.5, [harvey, rose]],
    [hotel, "Room 12 floorboard", "A loose floorboard under the bed. Something was kept here, then removed in a hurry.", nil, 48.0, 18.0, []],
    [tea_house, "Owner's warning", "\"Don't walk Lantern Street after the lamps are lit. They count you.\"", nil, 35.0, 55.0, everyone],
    [tea_house, "Ledger of lamp oil", "The tea house buys three times more lamp oil than it could ever burn.", nil, 80.0, 30.0, [rose]],
    [plant, "Pike's lantern", "The watchman's lantern, still warm, its glass cracked from the inside.", placeholder_image.call("Lantern", "600x600"), 15.0, 72.0, everyone],
    [plant, "Scorched work order", "A work order to rewire every street lamp on Lantern Street, signed by a name nobody at City Hall recognizes.", placeholder_image.call("Work order", "600x800"), 60.0, 45.0, [harvey, rose]],
    [plant, "Sealed basement door", "A steel door painted shut. Fresh scratches around the lock.", nil, 88.0, 85.0, []],
    [library, "1891 newspaper clipping", "\"LANTERN STREET LAMPS DARK FOR SECOND NIGHT. Two lamplighters missing.\"", placeholder_image.call("Clipping", "600x400"), 50.0, 50.0, [tom]],
  ]

  clue_rows.each do |scene, title, description, image, x, y, revealed_to|
    clue = scene.clues.create!({ :title => title, :description => description, :image => image, :x_percent => x, :y_percent => y })

    revealed_to.each do |member|
      ClueReveal.create!({ :clue => clue, :member => member })
    end
  end

  # Non-linear play: the group is back at the plant for a secret night visit
  lantern.update!({ :current_scene => plant })

  # Where everyone is standing
  Token.create!({ :scene => plant, :member => harvey, :x_percent => 22, :y_percent => 30 })
  Token.create!({ :scene => plant, :member => rose, :x_percent => 30, :y_percent => 36 })
  Token.create!({ :scene => hotel, :member => tom, :x_percent => 40, :y_percent => 50 })

  # ---------------------------------------------------------------- Table talk
  keeper_seat = lantern.keeper_seat
  start_time = 50.minutes.ago

  [
    [nil, "system", "Harvey Walters joined the table."],
    [nil, "system", "Rose Delacroix joined the table."],
    [nil, "system", "Tom Brennan joined the table."],
    [keeper_seat, "narration", "Night falls on Lantern Street. One by one, the lamps flicker out behind you as you reach the power plant."],
    [rose, "speech", "I'm not going in there without a light. Harvey, the lantern?"],
    [harvey, "speech", "It's still warm. Whoever dropped this was here minutes ago."],
    [harvey, "roll", ["Spot Hidden", 60, 23, "hard"]],
    [keeper_seat, "narration", "Under the lantern's cracked glass you notice a work order, scorched along one edge."],
    [tom, "roll", ["Listen", 40, 78, "failure"]],
    [rose, "roll", ["Sanity", 55, 72, "failure", "1/1d6", 4]],
    [rose, "speech", "Did anyone else hear that? Something is breathing behind the basement door."],
  ].each_with_index do |(seat, kind, content), index|
    the_message = lantern.messages.new({ :member => seat, :kind => kind, :created_at => start_time + (index * 4).minutes })

    if kind == "roll"
      skill, target, rolled, outcome, loss_expression, loss = content
      if skill == "Sanity"
        the_message.body = "#{seat.character_name} makes a Sanity check (#{target}): #{rolled} — Failure, loses #{loss_expression.split("/").last} = #{loss} SAN (#{target} → #{target - loss})"
      else
        the_message.body = "#{seat.character_name} rolls #{skill} (#{target}): #{rolled} — #{DiceRoll::OUTCOMES.fetch(outcome)}"
      end
      the_message.save!
      DiceRoll.create!({ :message => the_message, :expression => "1d100", :skill_name => skill, :target_value => target, :total => rolled, :breakdown => rolled.to_s, :outcome => outcome })
    else
      the_message.body = content
      the_message.save!
    end
  end

  # ---------------------------------------------------------------- Campaign 2: still planning
  harbor = Campaign.create!({
    :title => "Fog over the Harbor",
    :description => "Kingsport, 1926. A one-shot about a lighthouse that keeps signaling ships that never arrive.",
    :status => "planning",
    :invite_code => "HARBOR",
    :keeper => users.fetch("Erin"),
  })
  # Bob plays in both campaigns, with a different character in each
  harbor.members.create!({ :user => users.fetch("Bob"), :character_name => "Edith Marsh", :role => "investigator", :occupation => "Nurse", :age => 29,
    :str => 50, :con => 55, :siz => 50, :dex => 70, :app => 55, :int => 65, :pow => 60, :edu => 65, :luck => 55 })
  harbor.scenes.create!({ :title => "Lighthouse", :description => "The lamp room at the top of 112 iron steps.", :map_image => "/sample/lighthouse.svg" })

  puts "Created #{User.count} users, #{Campaign.count} campaigns, #{Member.count} members, #{Scene.count} scenes, #{Clue.count} clues, #{ClueReveal.count} clue reveals, #{Message.count} messages, #{Token.count} tokens."
  puts "Sign in as alice@example.com (Keeper) or bob@example.com (player); password: password"
end

namespace :demo do
  desc "Load the sample campaign if the database has no users yet (used on first deploy)"
  task({ :seed_if_empty => :environment }) do
    if ENV["SEED_DEMO_DATA"] != "true"
      puts "SEED_DEMO_DATA is not true; skipping demo data."
    elsif User.exists?
      puts "Users already exist; skipping demo data."
    else
      Rake::Task["sample_data"].invoke
    end
  end
end
