# frozen_string_literal: true

module RequestHelpers
  def post_json(path, body)
    post path, params: body.to_json, headers: { "Content-Type" => "application/json" }
  end

  def json
    response.parsed_body
  end
end
