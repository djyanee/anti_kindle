---
status: accepted
---

# Rules are enforced by model validations only

The rules for the data are checked only by the models' validations: for a book, a six-digit serial number, a title and an author that are not empty, and a 255-character limit on each; for a reader, a six-digit library card number, a name and a well-formed email. The database has no check constraints for them. It guarantees only three things:

- every column is `NOT NULL`, except a borrowing's return time, which is empty until the book is returned;
- uniqueness: a book's serial number, a reader's library card number, a reader's email exactly as stored (the model lowercases emails before saving, which is what makes them unique ignoring case), and at most one open borrowing per book (a unique index on the book limited to borrowings not yet returned);
- references: every borrowing points at a book and a reader that exist (foreign keys).

Uniqueness is guaranteed by the database because two requests can pass a uniqueness validation at the same moment, such as two staff borrowing the same book at once. A race that reaches an index is reported as the matching validation error, not as a 500.

Today every write goes through the API, or through seeds that use the models, and a second copy of each rule in SQL would have to be kept in step with the Ruby one for no gain.

Amended 2026-12-09 in chunk 3: uniqueness and references were added for readers and borrowings. The rule is unchanged: no check constraints.

## Consequences

- Anything that writes without going through validations can store a row that breaks the rules: a bulk import, raw SQL, `insert_all`, `upsert_all`, `update_all`, `update_column`, or a second application sharing the database. The API would then serve that row as if it were valid. Such a writer also skips the lowercasing, so it could store `Ann@X.org` beside `ann@x.org`.
- Add check constraints that mirror the validations before any such writer is introduced. Rows already stored must be checked first, or adding the constraint will fail.
