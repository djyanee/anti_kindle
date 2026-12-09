# frozen_string_literal: true

module Books
  # Records that a borrowed book is back, now. Returns the borrowing saved, or with its errors.
  #
  # There is no lock. Two returns of one borrowing sent at the same moment can both pass the check and both
  # succeed, the later time ending up in returned_at. The book is returned either way, which is what both
  # asked for, so the race is accepted. A return sent after another has finished is refused.
  class Return
    def self.call(borrowing)
      # Checked here, not as a model validation (ADR 0006 keeps data rules in the models): a returned
      # borrowing is valid data, and what is refused is the act of returning it again. The error is added
      # without validating, so the borrowing is handed back as is; a later valid? call would clear it.
      if borrowing.returned_at?
        borrowing.errors.add(:returned_at, :already_returned)
      else
        borrowing.update(returned_at: Time.current)
      end

      borrowing
    end
  end
end
