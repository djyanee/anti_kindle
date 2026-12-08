---
status: accepted
---

# Secrets are generated on first start

No secret is committed to the repo, written in the compose file or baked into the image. A one-shot `secrets` service runs before the others; if no secrets exist yet it writes random values as files into named volumes, which `db` and `web` mount read-only. It generates the Postgres superuser password, the app's database role password and the Rails secret key.

Each service has its own secrets volume holding only what it needs. `web` gets the app role's password and the secret key, and never the superuser's password: a shared volume would have let a compromised app log in to Postgres as superuser, which is what giving the app its own role is meant to prevent.

Two constraints pull against each other here. Credentials should be handled as they would be for a real production app, which rules out a value in the repo. And the brief requires that `docker compose up` on a fresh clone results in a working application, which rules out any setup step. Generating the secrets at first start satisfies both.

`config/credentials.yml.enc` is deleted: a fresh clone has no master key to decrypt it, and nothing reads it.

## Considered options

- **Throwaway values in the compose file.** The simplest option, and harmless while Postgres is unpublished, but it is a committed credential that would be dangerous if the file were ever reused on a server.
- **A gitignored `.env` with a committed `.env.example`.** The common pattern, but a fresh clone fails until someone copies the file.

## Consequences

- Every install has its own secrets, and they live only in Docker volumes. `docker compose down -v` removes them together with the data.
- The app reads its secrets from the files when it boots, not from environment variables set by the container's entrypoint, so a command run in the container with `docker compose exec` gets them too.
- The secrets volumes and the database volume must be removed together. Postgres applies its passwords only when it first initialises its data directory, so deleting one volume without the other leaves the app unable to log in.
