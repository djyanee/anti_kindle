# frozen_string_literal: true

class Book < ApplicationRecord
  normalizes :serial_number, :title, :author, with: ->(value) { value.strip }

  validates :serial_number, presence: true, uniqueness: true, format: { with: /\A[0-9]{6}\z/, allow_blank: true }
  validates :title, :author, presence: true, length: { maximum: 255 }

  # A book is borrowed while it has an open borrowing. Until borrowing exists, every book is available.
  def status
    "available"
  end
end
