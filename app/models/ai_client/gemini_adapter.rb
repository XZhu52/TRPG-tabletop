# Gemini generateContent with a JSON response schema (plain HTTP).
class AiClient::GeminiAdapter < AiClient
  ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"

  def generate_json(system:, prompt:, schema:)
    response = HTTP.timeout(120)
      .headers({ "x-goog-api-key" => @api_key })
      .post(format(ENDPOINT, ERB::Util.url_encode(@model)), :json => {
        :systemInstruction => { :parts => [{ :text => system }] },
        :contents => [{ :role => "user", :parts => [{ :text => prompt }] }],
        :generationConfig => { :responseMimeType => "application/json", :responseSchema => gemini_schema(schema) },
      })

    body = JSON.parse(response.body.to_s) rescue {}

    if !response.status.success?
      raise AiClient::Error, friendly_status_error(response.status.to_i, body.dig("error", "message").to_s[0, 200])
    end

    if body.dig("promptFeedback", "blockReason").present?
      raise AiClient::Error, "Gemini blocked this request. Try rewording the scenario text."
    end

    candidate = body.dig("candidates", 0) || {}

    if candidate["finishReason"] == "MAX_TOKENS"
      raise AiClient::Error, "The answer was cut off. Try a shorter scenario excerpt."
    end

    text = (candidate.dig("content", "parts") || []).map { |part| part["text"] }.join
    return parse_json(text)
  rescue HTTP::Error
    raise AiClient::Error, "Couldn't reach Google. Check the server's internet connection."
  end

  private

  # Gemini's responseSchema is an OpenAPI subset: no additionalProperties
  def gemini_schema(node)
    case node
    when Hash
      node.reject { |key, _| key.to_s == "additionalProperties" }.transform_values { |value| gemini_schema(value) }
    when Array
      node.map { |value| gemini_schema(value) }
    else
      node
    end
  end
end
