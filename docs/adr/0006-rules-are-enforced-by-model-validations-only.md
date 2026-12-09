---
status: accepted
---

# Rules are enforced by model validations only

The rules for a book's data are checked only by the model's validations: a six-digit serial number, a title and an author that are not empty, and a 255-character limit on each. The database has no check constraints for them. It guarantees only two things: every column is `NOT NULL`, and the serial number has a unique index, which is still needed because two requests can pass the uniqueness validation at the same moment.

Today every write goes through the API and so through the model, and a second copy of each rule in SQL would have to be kept in step with the Ruby one for no gain.

## Consequences

- Anything that writes without going through validations can store a book that breaks the rules: a bulk import, raw SQL, `insert_all`, `upsert_all`, `update_all`, `update_column`, or a second application sharing the database. The API would then serve that book as if it were valid.
- Add check constraints that mirror the validations before any such writer is introduced. Rows already stored must be checked first, or adding the constraint will fail.
