---
status: accepted
---

# Plain HTTP under compose

The app runs in the Rails production environment under `docker compose`, but serves plain HTTP: `force_ssl` and `assume_ssl` stay off. Compose is the local delivery artifact, there is no certificate on localhost, and forcing HTTPS would turn `curl http://localhost:3000` into a redirect instead of a response. The brief names no deployment target, so there is no TLS setup to configure for.

## Consequences

- Anything sent to the API, including readers' names and email addresses, travels unencrypted. That is acceptable only because the app is reachable on localhost alone.
- A real deployment must put a TLS-terminating proxy in front of the app and turn both settings on. This is the first thing to change before the app leaves a developer's or reviewer's machine.
