# Spec: Compose skeleton

Status: ready-for-agent
Built: 2026-12-08

Chunk 1 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number.

## Problem Statement

The brief requires that running `docker compose up` results in a working application backed by PostgreSQL. Today the repo is a bare Rails API skeleton with no compose file. Its only image is built for a production deployment that does not exist: it needs a secret key that a fresh clone does not have, and its database configuration expects three databases on an unnamed host. A reviewer who clones the repo cannot start it, and we have no way to tell whether a later change breaks startup.

## Solution

A reviewer clones the repo, runs `docker compose up`, and gets the API answering on `http://localhost:3000` with its database created and migrated. No file has to be created or edited first, and no secret is in the repo.

The stack is the delivery artifact only. Developers keep building and testing on their own machine with their own Ruby and Postgres.

One command, the smoke script, starts the stack from a clean state, checks that it answers, and removes it again. It is rerun after every later chunk.

## User Stories

1. As a reviewer, I want `docker compose up` to start the whole application on a fresh clone, so that I can evaluate it without any setup.
2. As a reviewer, I want the API to answer on `http://localhost:3000`, so that I can call it with `curl` without looking up a port.
3. As a reviewer, I want the database to be created and migrated automatically, so that I never have to run a database command.
4. As a reviewer, I want the stack to start without my creating an `.env` file or any other file, so that the first command I run works.
5. As a reviewer, I want the stack not to claim port 5432 on my machine, so that it does not collide with a Postgres I already run.
6. As a reviewer, I want to choose a different host port for the API, so that I can still run it when 3000 is taken.
7. As a reviewer, I want the application's logs in the `docker compose` output, so that I can see what the app is doing.
8. As a reviewer, I want a short "Run it" section in the README, so that I know the command, the URL and how to reset.
9. As a reviewer, I want one documented command that resets everything, so that I can return to a clean state.
10. As a reviewer, I want my data to survive stopping and starting the stack, so that I do not lose what I loaded between sessions.
11. As a reviewer, I want a crashed container to stay down, so that the first error is visible and not hidden by a restart loop.
12. As a reviewer, I want the stack not to come back by itself after I reboot, so that it runs only when I start it.
13. As a reviewer, I want to find no credentials in the repository, so that I can see secrets are handled as they would be in production.
14. As a reviewer, I want the application to connect to Postgres as a role that is not a superuser, so that I can see least privilege applied.
15. As a developer, I want to keep running the app and the tests on my host, so that my feedback loop does not go through a container build.
16. As a developer, I want the same database layout in development, test and production, so that what I test is what ships.
17. As a developer, I want one command that proves the stack starts from nothing, so that I can check it after every change.
18. As a developer, I want the smoke run to leave my own running stack and its data untouched, so that I can run it at any time.
19. As a developer, I want the smoke run to build what is on my disk, including uncommitted changes, so that I can test before I commit.
20. As a developer, I want the smoke run to prove the stack also starts a second time on its existing volumes, so that a restart cannot silently break.
21. As a developer, I want `bin/ci` to run the test suite, so that one quick command checks style, security and behaviour.
22. As a developer, I want `bin/ci` to stay quick and not need Docker, so that I can run it before every commit.
23. As a developer, I want the CI workflow to run the tests and the smoke script, so that a broken startup is caught as soon as the repo has a remote.
24. As a developer, I want a first request spec in place, so that later chunks have a pattern to follow.
25. As a developer, I want the image to contain no test or lint tooling, so that what ships is only what runs.
26. As a developer, I want the web container to report healthy only once it answers requests, so that scripts can wait for readiness reliably.
27. As a maintainer, I want unused deployment and cache scaffolding removed, so that nothing in the repo points at servers or databases that do not exist.
28. As a maintainer, I want the unusual choices recorded as ADRs, so that nobody "simplifies" them later without knowing why they were made.
29. As a maintainer, I want the compose file and README to say the setup is for local use only, so that nobody deploys it as it stands.
30. As a later chunk's implementer, I want Solid Queue left installed but unwired, so that chunk 5 can decide on background jobs without first undoing this chunk.

## Implementation Decisions

### What compose is

- Compose is the delivery artifact only. There is no bind-mounted source, no code reloading and no test run inside a container.
- The compose file is named `docker-compose.yml`, as the brief words it.
- The stack runs the existing image in the Rails production environment, with Thruster in front of Puma, as generated.
- The app serves plain HTTP. Rails' force-HTTPS settings stay off (ADR 0002).
- The API is published on host port 3000 by default, on the loopback address only, so it cannot be reached from another machine. The host port is overridable through an environment variable so the smoke run and a reviewer with a busy port can choose another.
- No service has a restart policy.

### Services

- **`secrets`**: a one-shot service that runs before the others. If no secrets exist yet, it writes random values as files and exits. It generates the Postgres superuser password, the app's database role password and the Rails secret key. It never overwrites existing values (ADR 0004). Each of `db` and `web` has its own secrets volume holding only what it needs, so `web` can never read the superuser's password.
- **`db`**: `postgres:18`, with a named data volume, not published to the host. It reads its superuser password from its secrets volume. On first initialisation an init script creates the app's own non-superuser role and a database owned by that role. It has a healthcheck that reports when Postgres accepts connections.
- **`web`**: built from the repo's Dockerfile. It starts only after `secrets` has completed and `db` is healthy. Its entrypoint creates or migrates the database on every start before the server boots. The app itself reads the secret files when it boots, so commands run in the container with `docker compose exec` work too. Its healthcheck calls the built-in `/up` unchanged (ADR 0003).
- There is no job worker. Whether one exists is chunk 5's decision.

### Database

- One Postgres database in every environment (ADR 0001).
- The production database configuration takes its host, database name and role from the environment and its password from the secret file. The Rails secret key is read from its file in the production environment configuration.
- Development and test keep their generated configuration: the host's own Postgres, reached as the developer's operating-system user.

### Removals and changes to the skeleton

- Kamal is removed: its hooks, deploy configuration, binstub and gem. The brief names no deployment target.
- `solid_cache` is removed: the gem, its configuration, its schema and the cache database. Production uses Rails' in-process memory store, since nothing calls the cache.
- The encrypted credentials file is removed. A fresh clone cannot decrypt it and nothing reads it.
- Solid Queue's gem and configuration files stay installed but unused. Only the wiring that points it at a separate queue database is removed: the queue database entry, the setting that connects to it, and the queue schema file. The production job adapter must not make the app fail at boot.
- The image excludes the test gem group as well as development.

### Smoke script

- One command, runnable locally and in CI.
- It builds from the working tree, uncommitted changes included.
- It runs under its own compose project name and its own host port, so it never touches another stack's containers, volumes or port.
- Sequence: start from a clean state, wait until healthy, request `/up` and expect 200; stop the stack keeping its volumes, start it again, expect 200 again; then tear down including volumes.
- It exits non-zero on any failure and tears down even when a check fails.

### CI

- `bin/ci` gains an RSpec step. It does not run the smoke script.
- The CI workflow gains a test job with a Postgres 18 service, and a separate smoke job.

### README

- A short "Run it" section only: the command, the URL, how to change the port, how to reset with `docker compose down -v`, and a note that the setup is for local use only.

## Testing Decisions

A good test here checks what an outsider can observe: an HTTP response on a published port, or a command's exit status. It does not assert on container internals, file contents inside volumes, or how the compose file is written.

Two seams, both the highest available:

- **The HTTP seam.** A request spec asserts that `GET /up` returns 200. It is the first request spec in the repo and the pattern later chunks follow for every endpoint.
- **The compose seam.** The smoke script drives the whole stack from outside, through the published port only. It is the only test of the image, the entrypoint, secret generation, database initialisation and service ordering. From chunk 2 on it also calls a real endpoint, which proves the database is reachable after boot.

Prior art: there are no specs in the repo yet. RSpec, FactoryBot and shoulda-matchers are configured, and specs run against the host's test database inside a transaction.

Not tested automatically: that a true fresh clone works. Locally the smoke script builds from the working tree, where ignored files can mask a missing one. The CI checkout is a fresh clone, but CI cannot run until the repo has a remote. Chunk 6 adds one manual clone-and-run.

## Out of Scope

- Any model, migration, endpoint or seed data. The stack answers `/up` and nothing else.
- A job worker, a queue adapter decision, and anything about email logging or previews (chunk 5).
- The full README with endpoint documentation (chunk 6).
- The manual fresh-clone check (chunk 6).
- TLS, a reverse proxy, a deployment target or a container registry.
- A containerised development environment.
- Creating a git remote.

## Further Notes

Facts that were open at design time, checked while building on 2026-12-08:

- The `postgres:18` image keeps its data under `/var/lib/postgresql`, not the `/var/lib/postgresql/data` of earlier versions. The data volume is mounted there.
- Both container users can read their secret files through a read-only mount. Each file is owned by the one user that reads it and is readable by nobody else.
- Preparing the database loads the schema and runs seeds when the init script has already created an empty database, and does so as the non-superuser role. A restart on the same volumes does not seed again. This was checked with a temporary migration, since the app has no schema yet.
- Until the first migration exists, Rails has no record that the database was initialised, so it runs the seeds on every start. The seed file is empty in this chunk, so nothing happens. Chunk 3 should still write seeds that are safe to run twice.

Two changes from the design, both made while building:

- Two secrets volumes, one per service, where the design had one. With one shared volume the app could have read the superuser's password.
- The app reads its secret files itself. With the entrypoint exporting them, any command run through `docker compose exec` failed for lack of a secret key.

The repo has no git remote, so the CI jobs cannot run yet. The smoke script and `bin/ci` were run locally.

The secrets volumes and the database volume must be removed together. Postgres applies passwords only when it first initialises its data directory, so removing one without the other leaves the app unable to log in. The README's reset command removes both.

No glossary terms came out of this chunk, and no question needed the librarian.
