---
status: accepted
---

# The health check does not query the database

The `web` container's healthcheck calls Rails' built-in `/up` unchanged. `/up` answers 200 once the app has booted and does not touch the database. We did not add a database check, because the container's entrypoint creates and migrates the database before the server starts: a healthy `/up` already means the database was reachable at boot.

A health check that depended on the database would also report the web container as unhealthy whenever the database has a brief fault, and an orchestrator acting on that would restart app processes that are not the cause.

## Consequences

- A green `/up` does not prove the database is still reachable after boot. The smoke script covers that by calling a real endpoint once one exists.
