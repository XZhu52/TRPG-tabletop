# Bring-your-own-key AI client. One interface, three providers:
#
#   client = AiClient.build(provider: "claude", api_key: "...", model: nil)
#   client.generate_json(system: "...", prompt: "...", schema: { ... })  # => Hash
#
# The API key comes from the user's browser with each request. It is never saved,
# never logged (see config/initializers/filter_parameter_logging.rb), and only sent to the
# provider the user picked.
class AiClient
  class Error < StandardError; end

  PROVIDERS = {
    "openai" => {
      :name => "OpenAI",
      :default_model => "gpt-4.1",
      :models => ["gpt-4.1", "gpt-4.1-mini", "gpt-4o"],
      :key_hint => "Starts with sk-. Create one at platform.openai.com.",
    },
    "claude" => {
      :name => "Claude (Anthropic)",
      :default_model => "claude-opus-5-5",
      :models => ["claude-opus-5-5", "claude-sonnet-5-5", "claude-haiku-5-5"],
      :key_hint => "Starts with sk-ant-. Create one at console.anthropic.com.",
    },
    "gemini" => {
      :name => "Gemini (Google)",
      :default_model => "gemini-2.5-flash",
      :models => ["gemini-2.5-flash", "gemini-2.5-pro"],
      :key_hint => "Create one at aistudio.google.com.",
    },
  }

  MODEL_FORMAT = /\A[A-Za-z0-9][A-Za-z0-9._:\-\/]{0,79}\z/

  def self.build(provider:, api_key:, model: nil)
    settings = PROVIDERS[provider.to_s]

    if settings == nil
      raise Error, "Pick an AI provider in AI settings."
    end

    if api_key.to_s.strip.empty?
      raise Error, "Add your #{settings.fetch(:name)} API key in AI settings."
    end

    chosen_model = model.to_s.strip.presence || settings.fetch(:default_model)

    if !chosen_model.match?(MODEL_FORMAT)
      raise Error, "That model name doesn't look right."
    end

    adapter =
      case provider.to_s
      when "claude" then AiClient::ClaudeAdapter
      when "openai" then AiClient::OpenaiAdapter
      when "gemini" then AiClient::GeminiAdapter
      end

    return adapter.new(api_key: api_key.to_s.strip, model: chosen_model)
  end

  # Shared helpers for adapters

  def initialize(api_key:, model:)
    @api_key = api_key
    @model = model
  end

  attr_reader :model

  private

  def parse_json(text)
    return JSON.parse(text.to_s)
  rescue JSON::ParserError
    raise Error, "The AI answered in a format I couldn't read. Try again."
  end

  def friendly_status_error(status, provider_message = nil)
    case status
    when 400 then "The AI provider rejected the request#{": #{provider_message}" if provider_message.present?}"
    when 401, 403 then "Your API key was rejected. Check it in AI settings."
    when 404 then "That model isn't available for your key. Pick another in AI settings."
    when 429 then "The AI provider is rate-limiting your key. Wait a moment and try again."
    when 500..599 then "The AI provider is having trouble right now. Try again shortly."
    else "The AI request failed (HTTP #{status})."
    end
  end
end
