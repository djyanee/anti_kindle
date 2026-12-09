# Library API

An API that library staff use to track and update the status of the books the library owns.

## Run it

You need Docker. From a fresh clone:

```sh
docker compose up
```

The API is then at <http://localhost:3000>. No setup comes first: the stack creates its own database and generates its own secrets the first time it starts.

```sh
curl -i http://localhost:3000/up
```

- **Another port.** If port 3000 is taken, choose another: `API_PORT=3001 docker compose up`.
- **Stop.** `Ctrl-C`, or `docker compose down`. Your data is kept for the next start.
- **Reset.** `docker compose down -v` removes the data and the generated secrets together. The next start begins from nothing.
- **After changing the code.** `docker compose up --build`.

This setup is for local use only. The API is published on localhost over plain HTTP, and the database is not published at all.

## Possible improvements

- **One shape for every error response.** Today only a validation failure has a body of its own: a 422 with `{"errors": [{"field", "code", "message"}]}`. Every other error gets the right status from Rails' defaults, in a different shape: `{"status": 404, "error": "Not Found"}` under `/v1`, a bare 415 for a body that is not JSON, and for an unknown route a body that depends on the request's `Accept` header (empty for plain `curl`). Standardising on one shape, such as RFC 9457 problem details (`application/problem+json`), would let a client handle every failure the same way. Errors raised before a controller runs (unknown routes, unparseable JSON) would need a custom `config.exceptions_app`, and a 500 must never reveal the exception's message.
- **Borrowing as a log of events.** Today a borrowing is one row that is updated when the book comes back: it records when the book was borrowed and, once it is returned, when it came back. Instead, every borrow and every return could be stored as its own row that is never changed afterwards. A book's status would then be read from its most recent event (borrowed, or returned), and its borrowing history would be the list of its events. Nothing would be overwritten, so the record of what happened at the desk would be complete. In exchange, working out a book's status means finding its latest event, and the rule that a book is out with only one reader at a time can no longer be a unique index on open borrowings: it needs another guarantee, such as a lock on the book while an event is recorded. This is only a possibility, not a plan.
