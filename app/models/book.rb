# frozen_string_literal: true

class Book < ApplicationRecord
  # Deleting a book erases its whole borrowing history, an open borrowing included (ADR 0005).
  # delete_all, not destroy: one DELETE for all of them, since a borrowing has no callbacks or associations
  # of its own to run. If it gains either, such as sent reminders recorded against it, switch to destroy.
  has_many :borrowings, dependent: :delete_all
  has_one :open_borrowing, -> { open }, class_name: "Borrowing", inverse_of: :book

  normalizes :serial_number, :title, :author, with: ->(value) { value.strip }

  # Exactly six ASCII digits, never padded. The Reader's library card number has the same rule, written out
  # separately on purpose: it is simple, and the two numbers are different things whose rules may change
  # apart, which a shared rule would make harder.
  validates :serial_number, presence: true, uniqueness: true, format: { with: /\A[0-9]{6}\z/, allow_blank: true }
  validates :title, :author, presence: true, length: { maximum: 255 }

  # A book is borrowed while it has an open borrowing. Never stored.
  def status
    open_borrowing ? "borrowed" : "available"
  end
end
