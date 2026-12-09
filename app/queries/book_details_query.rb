# frozen_string_literal: true

# One book to show, with its whole borrowing history and its open borrowing, rendered by BookDetailsResource.
# The query loads the rows and is also what the resource renders.
#
# It runs three queries however long the history is: the book, its borrowings in order, and their readers.
# That is why it exists: the open borrowing is taken from the loaded history, where loading it on its own as
# well would make it five. Status, borrowing and history all come from the same rows, so they cannot
# contradict each other.
class BookDetailsQuery
  attr_reader :borrowing_history

  delegate :id, :serial_number, :title, :author, to: :book

  # The history is newest first: by created_at descending, tied by id descending so the order is deterministic.
  # created_at and borrowed_at hold the same moment, since the tool sets both when it records the borrowing and
  # takes no earlier date.
  def initialize(id)
    @book = Book.find(id)
    @borrowing_history = @book.borrowings.order(created_at: :desc, id: :desc).includes(:reader).to_a
  end

  # The newest borrowing if it is not returned, otherwise none. A book's open borrowing is always its newest:
  # a borrowing can be created only once the previous one is returned, which the partial unique index on open
  # borrowings guarantees (ADR 0006 as amended).
  def open_borrowing
    newest = borrowing_history.first
    newest unless newest&.returned_at?
  end

  def status
    Book.status(open_borrowing)
  end

  private

  attr_reader :book
end
