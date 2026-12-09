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
  def due_on
    borrowed_at.in_time_zone.to_date + DAYS_UNTIL_DUE
  end
end
