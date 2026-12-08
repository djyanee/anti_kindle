---
status: accepted
---

# One database in every environment

Rails generated a production layout with three databases (primary, cache, queue) and a development and test layout with one. We use a single Postgres database in every environment: `solid_cache` is removed because nothing in the brief needs a cache, and if background jobs use Solid Queue its tables live in the main database through an ordinary migration.

Separate databases exist so that heavy cache and job traffic can move to their own servers. A one-branch library with three staff on the circulation desk will not produce that load, and the split would have cost us a database nothing uses, three databases to create and reset, and a job setup that runs only in production and never on a developer's machine or in the test suite.

## Considered options

- **Keep the generated three databases.** No config changes and the Rails default, at the costs above.
- **Two databases, dropping only the cache.** Removes the unused database but keeps production different from development and test.

## Consequences

- Job polling shares the database with application data. If job volume ever competes with desk traffic, moving Solid Queue to its own database is the first thing to revisit.
