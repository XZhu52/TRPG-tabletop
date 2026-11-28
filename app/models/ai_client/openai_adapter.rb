# OpenAI Chat Completions with a strict JSON schema response format (plain HTTP).
class AiClient::OpenaiAdapter < AiClient
  ENDPOINT = "https://api.openai.com/v1/chat/completions"

  def generate_json(system:, prompt:, schema:)
    response = HTTP.timeout(120)
      .auth("Bearer #{@api_key}")
      .post(ENDPOINT, :json => {
        :model => @model,
        :messages => [{ :role => "system", :content => system }, { :role => "user", :content => prompt }],
        :response_format => { :type => "json_schema", :json_schema => { :name => "result", :strict => true, :schema => schema } },
      })

    body = JSON.parse(response.body.to_s) rescue {}

    if !response.status.success?
      raise AiClient::Error, friendly_status_error(response.status.to_i, body.dig("error", "message").to_s[0, 200])
    end

    choice = body.dig("choices", 0) || {}

    if choice.dig("message", "refusal").present?
      raise AiClient::Error, "The model declined this request. Try rewording the scenario text."
    end

    if choice["finish_reason"] == "length"
      raise AiClient::Error, "The answer was cut off. Try a shorter scenario excerpt."
    end

    return parse_json(choice.dig("message", "content"))
  rescue HTTP::Error
    raise AiClient::Error, "Couldn't reach OpenAI. Check the server's internet connection."
  end
end
