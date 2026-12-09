# frozen_string_literal: true

# One validation error: the field that broke a rule, Rails' error type as its code, and Rails' message.
# A collection renders under "errors": { "errors": [...] }.
class ErrorResource
  include Alba::Resource

  root_key :error, :errors

  attribute(:field) { it.attribute.to_s }
  attribute(:code) { it.type.to_s }
  attributes :message
end
