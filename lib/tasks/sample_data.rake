desc "Fill the database tables with some sample data"
task({ :sample_data => :environment }) do
  if Rails.env.production?
    abort("sample_data deletes every record, so it does not run in production.")
  end

  puts "Deleting existing data..."

  # Delete in reverse dependency order so no row points at a deleted row
  ClueReveal.delete_all
  Clue.delete_all
  Campaign.update_all({ :current_scene_id => nil })
  Scene.delete_all
  Member.delete_all
  Campaign.delete_all
  User.delete_all

  # Start ids at 1 again so URLs like /campaigns/1 are predictable
  ["users", "campaigns", "members", "scenes", "clues", "clue_reveals"].each do |table|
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

  hotel = lantern.scenes.create!({
    :title => "Hotel Lobby",
    :description => "The Miskatonic Arms. Brass fixtures, a sleepy desk clerk, and a guest register nobody has bothered to lock away.",
    :map_image => placeholder_image.call("Hotel Lobby"),
  })
  tea_house = lantern.scenes.create!({
    :title => "Tea House",
    :description => "A narrow tea house on Lantern Street. The owner keeps the shutters closed even at noon.",
    :map_image => placeholder_image.call("Tea House"),
  })
  plant = lantern.scenes.create!({
    :title => "Power Plant",
    :description => "The new municipal power plant hums on the river bank. A side door hangs open on one hinge.",
    :map_image => placeholder_image.call("Power Plant"),
  })
  library = lantern.scenes.create!({
    :title => "Town Library",
    :description => "The reading room smells of dust and lamp oil. The newspaper archive is in the basement.",
    :map_image => placeholder_image.call("Town Library"),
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

  # ---------------------------------------------------------------- Campaign 2: still planning
  harbor = Campaign.create!({
    :title => "Fog over the Harbor",
    :description => "Kingsport, 1926. A one-shot about a lighthouse that keeps signaling ships that never arrive.",
    :status => "planning",
    :invite_code => "HARBOR",
    :keeper => users.fetch("Erin"),
  })
  # Bob plays in both campaigns, with a different character in each
  harbor.members.create!({ :user => users.fetch("Bob"), :character_name => "Edith Marsh", :role => "investigator" })
  harbor.scenes.create!({ :title => "Lighthouse", :description => "The lamp room at the top of 112 iron steps.", :map_image => placeholder_image.call("Lighthouse") })

  puts "Created #{User.count} users, #{Campaign.count} campaigns, #{Member.count} members, #{Scene.count} scenes, #{Clue.count} clues, #{ClueReveal.count} clue reveals."
  puts "Sign in as alice@example.com (Keeper) or bob@example.com (player); password: password"
end
