Rails.application.routes.draw do
  # Home page: the list of campaigns
  get("/", { :controller => "campaigns", :action => "index" })

  #------------------------------
  # Campaigns

  post("/insert_campaign", { :controller => "campaigns", :action => "create" })
  get("/campaigns", { :controller => "campaigns", :action => "index" })
  get("/campaigns/:path_id", { :controller => "campaigns", :action => "show" })
  post("/modify_campaign/:path_id", { :controller => "campaigns", :action => "update" })
  get("/delete_campaign/:path_id", { :controller => "campaigns", :action => "destroy" })

  # The clue log: every clue revealed to me in this campaign (Keeper sees all)
  get("/campaigns/:path_id/clues", { :controller => "campaigns", :action => "clue_log" })

  #------------------------------
  # Joining and seats

  get("/join", { :controller => "members", :action => "join_form" })
  post("/join", { :controller => "members", :action => "join" })
  post("/modify_member/:path_id", { :controller => "members", :action => "update" })
  get("/delete_member/:path_id", { :controller => "members", :action => "destroy" })

  #------------------------------
  # Scenes (Keeper creates and edits; members view)

  post("/campaigns/:campaign_id/insert_scene", { :controller => "scenes", :action => "create" })
  get("/scenes/:path_id", { :controller => "scenes", :action => "show" })
  post("/modify_scene/:path_id", { :controller => "scenes", :action => "update" })
  post("/scenes/:path_id/make_current", { :controller => "scenes", :action => "make_current" })
  get("/scenes/:path_id/map_editor", { :controller => "scenes", :action => "map_editor" })
  post("/scenes/:path_id/map_drawing", { :controller => "scenes", :action => "save_map_drawing" })
  get("/delete_scene/:path_id", { :controller => "scenes", :action => "destroy" })

  #------------------------------
  # Clues (Keeper only) and reveals

  post("/scenes/:scene_id/insert_clue", { :controller => "clues", :action => "create" })
  post("/modify_clue/:path_id", { :controller => "clues", :action => "update" })
  get("/delete_clue/:path_id", { :controller => "clues", :action => "destroy" })
  post("/clues/:path_id/reveal", { :controller => "clues", :action => "reveal" })

  #------------------------------
  # Tokens on the map

  post("/scenes/:scene_id/tokens", { :controller => "tokens", :action => "move" })
  post("/scenes/:scene_id/tokens/remove", { :controller => "tokens", :action => "remove" })

  #------------------------------
  # Chat and dice

  post("/campaigns/:campaign_id/messages", { :controller => "messages", :action => "create" })

  #------------------------------
  # AI assistant (bring your own API key)

  get("/ai_settings", { :controller => "ai", :action => "settings" })
  post("/ai/test", { :controller => "ai", :action => "test" })
  post("/scenes/:scene_id/clue_suggestions", { :controller => "ai", :action => "clue_suggestions" })

  # Serves uploads stored in the database (production)
  mount ActiveStorageDB::Engine => "/active_storage_db"

  #------------------------------
  # User account

  get("/user_sign_up", { :controller => "user_authentication", :action => "sign_up_form" })
  post("/insert_user", { :controller => "user_authentication", :action => "create" })
  get("/edit_user_profile", { :controller => "user_authentication", :action => "edit_profile_form" })
  post("/modify_user", { :controller => "user_authentication", :action => "update" })
  get("/cancel_user_account", { :controller => "user_authentication", :action => "destroy" })
  get("/user_sign_in", { :controller => "user_authentication", :action => "sign_in_form" })
  post("/user_verify_credentials", { :controller => "user_authentication", :action => "create_cookie" })
  get("/user_sign_out", { :controller => "user_authentication", :action => "destroy_cookies" })

  #------------------------------

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Render's health check (healthCheckPath in render.yaml) and the Docker HEALTHCHECK use it.
  get "up" => "rails/health#show", as: :rails_health_check
end
