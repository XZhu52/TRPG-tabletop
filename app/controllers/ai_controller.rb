class AiController < ApplicationController
  # The AI settings page. The key itself lives only in this browser (localStorage).
  def settings
    render({ :template => "ai_templates/settings" })
  end

  # A tiny request that proves the key, provider, and model work
  def test
    client = build_client
    result = client.generate_json(
      system: "You check that an API connection works.",
      prompt: "Reply with ok set to true.",
      schema: { "type" => "object", "properties" => { "ok" => { "type" => "boolean" } }, "required" => ["ok"], "additionalProperties" => false }
    )

    render({ :json => { :ok => result["ok"] == true, :model => client.model } })
  rescue AiClient::Error => error
    render({ :json => { :ok => false, :error => error.message }, :status => :unprocessable_entity })
  end

  # Keeper only: suggested scene description and clues from pasted scenario text
  def clue_suggestions
    the_scene = Scene.where({ :id => params.fetch("scene_id") }).first

    if the_scene == nil || the_scene.campaign.keeper_id != @current_user.id
      render({ :json => { :ok => false, :error => "Only the Keeper can use the clue assistant." }, :status => :forbidden })
      return
    end

    suggestions = ClueAssistant.new(build_client).suggest(scene_title: the_scene.title, scenario_text: params.fetch("scenario_text", ""))
    render({ :json => { :ok => true }.merge(suggestions) })
  rescue AiClient::Error => error
    render({ :json => { :ok => false, :error => error.message }, :status => :unprocessable_entity })
  end

  private

  # The key arrives in a header so it never shows up in URLs or form logs
  def build_client
    return AiClient.build(
      provider: params.fetch("provider", ""),
      model: params.fetch("model", ""),
      api_key: request.headers["X-AI-Key"].to_s
    )
  end
end
