# frozen_string_literal: true

class Reader < ApplicationRecord
  normalizes :card_number, :name, with: ->(value) { value.strip }
  normalizes :email, with: ->(value) { value.strip.downcase }

  validates :name, presence: true, length: { maximum: 255 }
  # Exactly six ASCII digits, never padded. The Book's serial number has the same rule, written out
  # separately on purpose: it is simple, and the two numbers are different things whose rules may change
  # apart, which a shared rule would make harder.
  validates :card_number, presence: true, uniqueness: true, format: { with: /\A[0-9]{6}\z/, allow_blank: true }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }

  # Readers with at least one book out that is due back on the given day: those a reminder for that day goes to.
  scope :with_books_due_on, ->(day) { where(id: Borrowing.open.due_on(day).select(:reader_id)) }
end
