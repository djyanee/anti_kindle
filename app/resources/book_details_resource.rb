# frozen_string_literal: true

# One book looked up: the book, and its open borrowing, or null when it is available.
#
# The open borrowing is rendered whole, so its book_id (always this book's id) and returned_at (always null,
# since it is open) are not needed here. They are kept so that a borrowing has one shape everywhere.
class BookDetailsResource < BookResource
  one :open_borrowing, key: :borrowing, resource: BorrowingResource
end
