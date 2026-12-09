# frozen_string_literal: true

# One book looked up, from a BookDetailsQuery: the book, its open borrowing (null when it is available), and
# its borrowing history.
#
# The open borrowing is rendered on its own as `borrowing` and again as the first entry of
# `borrowing_history`. It stays on its own so that a client finds the borrowing to return without searching
# the history, and so that the response chunk 3 introduced is unchanged.
#
# Every borrowing is rendered whole by BorrowingResource, so its book_id (always this book's id) and, for the
# open one, returned_at (always null) are not needed here. They are kept so that a borrowing has one shape
# everywhere.
#
# The history is every borrowing of the book, newest first (the order is defined in BookDetailsQuery),
# and is not paged: a copy borrowed every month for twenty years has about 240 borrowings, a small response.
# If histories ever grow far beyond that, the move is a separate GET /v1/books/:id/borrowings, paged like the
# other lists, with show returning the book and its open borrowing only.
#
# Each borrowing shows its reader's record as it is now, not a copy taken when the book was borrowed. Readers
# cannot be edited today, so the two are the same; if reader editing is added, an old borrowing will show the
# reader's new name and email.
class BookDetailsResource < BookResource
  one :open_borrowing, key: :borrowing, resource: BorrowingResource
  many :borrowing_history, resource: BorrowingResource
end
