# Claude through the official Anthropic Ruby SDK (Messages API).
class AiClient::ClaudeAdapter < AiClient
  def generate_json(system:, prompt:, schema:)
    # base_url is pinned so an ANTHROPIC_BASE_URL in the server's environment can't redirect a user's key
    client = Anthropic::Client.new(api_key: @api_key, base_url: "https://api.anthropic.com", max_retries: 1, timeout: 120)

    message = client.beta.messages.create(
      model: @model.to_sym,
      max_tokens: 16000,
      system_: system,
      messages: [{ role: "user", content: prompt }],
      output_config: { effort: :medium, format: { type: :json_schema, schema: schema } },
      # If Claude declines, the API retries on a suitable substitute model
      fallbacks: :default,
      betas: ["server-side-fallback-2026-07-01"]
    )

    if message.stop_reason == :refusal
      raise AiClient::Error, "Claude declined this request. Try rewording the scenario text."
    end

    if message.stop_reason == :max_tokens
      raise AiClient::Error, "The answer was cut off. Try a shorter scenario excerpt."
    end

    text = message.content.select { |block| block.type == :text }.map(&:text).join
    return parse_json(text)
  rescue Anthropic::Errors::AuthenticationError, Anthropic::Errors::PermissionDeniedError
    raise AiClient::Error, friendly_status_error(401)
  rescue Anthropic::Errors::NotFoundError
    raise AiClient::Error, friendly_status_error(404)
  rescue Anthropic::Errors::RateLimitError
    raise AiClient::Error, friendly_status_error(429)
  rescue Anthropic::Errors::BadRequestError => error
    raise AiClient::Error, friendly_status_error(400, error.message.to_s[0, 200])
  rescue Anthropic::Errors::APIStatusError => error
    raise AiClient::Error, friendly_status_error(error.status.to_i)
  rescue Anthropic::Errors::APIConnectionError
    raise AiClient::Error, "Couldn't reach Anthropic. Check the server's internet connection."
  end
end
