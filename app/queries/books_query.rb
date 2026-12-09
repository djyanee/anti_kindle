# frozen_string_literal: true

# The books to list, in the order they were added, each with its open borrowing loaded.
class BooksQuery
  # serial_number: an exact match when given; nil lists every book.
  def initialize(serial_number: nil)
    @serial_number = serial_number
  end

  # The open borrowings are preloaded, so a page costs two queries rather than one per book. If that ever
  # matters, an EXISTS subquery selected with the page gives each book's status in a single query without
  # loading any borrowing, at the cost of a second way for Book#status to work it out.
  def call
    filter_by_serial_number(Book.order(:id).includes(:open_borrowing))
  end

  private

  attr_reader :serial_number

  def filter_by_serial_number(books)
    return books if serial_number.nil?

    books.where(serial_number:)
  end
end
