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
