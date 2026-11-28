Rails.application.routes.draw do
  # Routes for the Clue reveal resource:

  # CREATE
  post("/insert_clue_reveal", { :controller => "clue_reveals", :action => "create" })

  # READ
  get("/clue_reveals", { :controller => "clue_reveals", :action => "index" })

  get("/clue_reveals/:path_id", { :controller => "clue_reveals", :action => "show" })

  # UPDATE

  post("/modify_clue_reveal/:path_id", { :controller => "clue_reveals", :action => "update" })

  # DELETE
  get("/delete_clue_reveal/:path_id", { :controller => "clue_reveals", :action => "destroy" })

  #------------------------------

  # Routes for the Clue resource:

  # CREATE
  post("/insert_clue", { :controller => "clues", :action => "create" })

  # READ
  get("/clues", { :controller => "clues", :action => "index" })

  get("/clues/:path_id", { :controller => "clues", :action => "show" })

  # UPDATE

  post("/modify_clue/:path_id", { :controller => "clues", :action => "update" })

  # DELETE
  get("/delete_clue/:path_id", { :controller => "clues", :action => "destroy" })

  #------------------------------

  # Routes for the Scene resource:

  # CREATE
  post("/insert_scene", { :controller => "scenes", :action => "create" })

  # READ
  get("/scenes", { :controller => "scenes", :action => "index" })

  get("/scenes/:path_id", { :controller => "scenes", :action => "show" })

  # UPDATE

  post("/modify_scene/:path_id", { :controller => "scenes", :action => "update" })

  # DELETE
  get("/delete_scene/:path_id", { :controller => "scenes", :action => "destroy" })

  #------------------------------

  # Routes for joining a campaign with an invite code:
  get("/join", { :controller => "members", :action => "join_form" })
  post("/join", { :controller => "members", :action => "join" })

  # Routes for the Member resource:

  # CREATE
  post("/insert_member", { :controller => "members", :action => "create" })

  # READ
  get("/members", { :controller => "members", :action => "index" })

  get("/members/:path_id", { :controller => "members", :action => "show" })

  # UPDATE

  post("/modify_member/:path_id", { :controller => "members", :action => "update" })

  # DELETE
  get("/delete_member/:path_id", { :controller => "members", :action => "destroy" })

  #------------------------------

  # Routes for the Campaign resource:

  # CREATE
  post("/insert_campaign", { :controller => "campaigns", :action => "create" })

  # READ
  get("/campaigns", { :controller => "campaigns", :action => "index" })

  get("/campaigns/:path_id", { :controller => "campaigns", :action => "show" })

  # UPDATE

  post("/modify_campaign/:path_id", { :controller => "campaigns", :action => "update" })

  # DELETE
  get("/delete_campaign/:path_id", { :controller => "campaigns", :action => "destroy" })

  #------------------------------

  # Routes for the User account:

  # SIGN UP FORM
  get("/user_sign_up", { :controller => "user_authentication", :action => "sign_up_form" })        
  # CREATE RECORD
  post("/insert_user", { :controller => "user_authentication", :action => "create"  })
      
  # EDIT PROFILE FORM        
  get("/edit_user_profile", { :controller => "user_authentication", :action => "edit_profile_form" })       
  # UPDATE RECORD
  post("/modify_user", { :controller => "user_authentication", :action => "update" })
  
  # DELETE RECORD
  get("/cancel_user_account", { :controller => "user_authentication", :action => "destroy" })

  # ------------------------------

  # SIGN IN FORM
  get("/user_sign_in", { :controller => "user_authentication", :action => "sign_in_form" })
  # AUTHENTICATE AND STORE COOKIE
  post("/user_verify_credentials", { :controller => "user_authentication", :action => "create_cookie" })
  
  # SIGN OUT        
  get("/user_sign_out", { :controller => "user_authentication", :action => "destroy_cookies" })
             
  #------------------------------

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Render's health check (healthCheckPath in render.yaml) and the Docker HEALTHCHECK use it.
  get "up" => "rails/health#show", as: :rails_health_check

  # Home page: the list of campaigns
  get("/", { :controller => "campaigns", :action => "index" })
end
