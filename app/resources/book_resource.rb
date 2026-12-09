# frozen_string_literal: true

class BookResource
  include Alba::Resource

  attributes :id, :serial_number, :title, :author, :status
end
