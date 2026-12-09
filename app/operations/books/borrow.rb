# frozen_string_literal: true

module Books
  # Records that a reader borrows a book, now. Returns the borrowing saved, or unsaved with its errors.
  class Borrow
    def self.call(attributes)
      borrowing = Borrowing.new(attributes)
      borrowing.borrowed_at = Time.current
      borrowing.tap(&:save)
    rescue ActiveRecord::RecordNotUnique
      # Two simultaneous borrows of one book can both pass the validation; the partial unique index stops the
      # second. It is the borrowings table's only unique index, so this is always it.
      borrowing.errors.add(:book, :taken)
      borrowing
    end
  end
end
