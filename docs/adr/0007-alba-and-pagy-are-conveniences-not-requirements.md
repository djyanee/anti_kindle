---
status: accepted
---

# Alba and Pagy are conveniences, not requirements

The API renders JSON with Alba and pages the book list with Pagy. Neither is needed. Both were picked for this project's convenience, not because the problem demands them, and either should be weighed on its own merits when a real project's stack is chosen.

- **Alba** turns a book, a list's paging data and each validation error into JSON. A plain Ruby method or class returning a hash does the same for a handful of fields, and so does Rails' `as_json`. Alba earns its place when many resources share nested or conditional attributes.
- **Pagy** slices the list into pages of 20 and reports the page numbers. `limit` and `offset`, a count, and a few lines of arithmetic do the same. Pagy earns its place when an app needs several kinds of paging (keyset, countless, calendar) or paging links in many places.

## Considered options

- **Plain Ruby for both.** No dependencies to upgrade or audit, and nothing a reader has to learn. The code is short at this size, but each new resource or paged list repeats it.

## Consequences

- Each gem is a dependency to keep up to date and to audit. Pagy in particular has changed its API between major versions.
- Taking either out later means rewriting every serializer or every paged endpoint, so the choice gets harder to undo as the API grows.
- Pagy's defaults set the list's behaviour: 20 books per page, no client-chosen page size, a missing, zero or non-numeric page read as page 1, and a page past the end returned empty rather than as an error.
