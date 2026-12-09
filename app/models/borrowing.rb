# frozen_string_literal: true

class Borrowing < ApplicationRecord
  # How long a reader keeps a book. Changing it moves the due date of every borrowing, open and returned (ADR 0008).
  DAYS_UNTIL_DUE = 30

  # Required: a missing or unknown book or reader is reported under book or reader, as "must exist".
  belongs_to :book
  belongs_to :reader

  scope :open, -> { where(returned_at: nil) }

  # At most one open borrowing per book, mirroring the partial unique index: only open borrowings are
  # compared, and a returned borrowing is never checked, as the index ignores it.
  # Reported under book, like a missing book, so a client sees one name for the field.
  validates :book, uniqueness: { conditions: -> { open } }, unless: :returned_at?

  # The library's calendar day the book was borrowed on, plus the days a reader keeps it. Times are in the
  # application's time zone, Europe/Warsaw, so the day is Wrocław's day whatever the server's zone.
  #
  # The due_on scope below is the same rule read the other way, from a due date back to borrowed_at. Changing
  # one means changing the other.
  def due_on
    borrowed_at.in_time_zone.to_date + DAYS_UNTIL_DUE
  end

  # Borrowings due on the given day: borrowed at any time during the library's calendar day DAYS_UNTIL_DUE days
  # before it, from the start of that Warsaw day up to the start of the next. A range on borrowed_at, so no SQL
  # time zone function is involved.
  scope :due_on, ->(day) {
    borrowed_on = day - DAYS_UNTIL_DUE
    where(borrowed_at: borrowed_on.in_time_zone...(borrowed_on + 1).in_time_zone)
  }
end
