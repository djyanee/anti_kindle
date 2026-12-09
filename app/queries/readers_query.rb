# frozen_string_literal: true

# The readers to list, by id.
class ReadersQuery
  # card_number: an exact match when given; nil lists every reader. The value is trimmed like a stored
  # card number, because Reader's normalization also applies to the values given to `where`.
  def initialize(card_number: nil)
    @card_number = card_number
  end

  def call
    filter_by_card_number(Reader.order(:id))
  end

  private

  attr_reader :card_number

  def filter_by_card_number(readers)
    return readers if card_number.nil?

    readers.where(card_number:)
  end
end
