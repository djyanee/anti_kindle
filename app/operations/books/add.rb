# frozen_string_literal: true

module Books
  # Adds a book. Returns it saved, or unsaved with its errors.
  class Add
    def self.call(attributes)
      book = Book.new(attributes)
      book.tap(&:save)
    rescue ActiveRecord::RecordNotUnique
      # Two simultaneous adds of one serial number can both pass the uniqueness validation; the unique
      # index stops the second. The serial number is the only unique column, so this is always it.
      book.errors.add(:serial_number, :taken)
      book
    end
  end
end
