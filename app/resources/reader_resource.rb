# frozen_string_literal: true

class ReaderResource
  include Alba::Resource

  attributes :id, :card_number, :name, :email
end
