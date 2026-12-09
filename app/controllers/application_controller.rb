# frozen_string_literal: true

# Errors raised in an action (a missing record, a missing parameter) are not rescued here:
# Rails maps them to their status (404, 400) and answers with its default error response.
class ApplicationController < ActionController::API
  include Pagy::Method

  before_action :require_json_body, if: -> { request.post? || request.put? || request.patch? }

  private

  # The API accepts only JSON bodies. A charset parameter is fine: media_type leaves it out.
  def require_json_body
    head :unsupported_media_type unless request.media_type == "application/json"
  end

  # A 422 listing each field that broke a rule. `errors.objects`, not `errors.to_a`, which gives full messages.
  def render_invalid(record)
    render json: ErrorResource.new(record.errors.objects).serialize, status: :unprocessable_content
  end
end
