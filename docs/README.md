# CSNG Assistant Reference

A concise, assistant-facing knowledge set containing durable project conventions and design guidance. It is intentionally selective: the source references were mined for principles that remain useful, not copied as historical records.

## How to use this reference

1. The user's latest explicit direction takes precedence.
2. The current CSNG repository and its current standards take precedence over this reference.
3. Use these notes for durable conventions that are easy to lose between conversations.
4. Verify implementation details against current source and authoritative upstream material before relying on them. A design principle does not prove that a particular function, path, variable, package, or lifecycle hook exists.
5. Keep version-specific findings tied to the version and source that were actually checked.

## Documents

- [Application build principles](application-build-principles.md) — research-first native installation, app layout, runtime dependencies, configuration ownership, systemd, and acceptance checks.
- [Implementation boundaries and lifecycle discipline](implementation-boundaries.md) — explicit side effects, shared versus application-owned decisions, generated-state ownership, and repeatable reconciliation.

## Maintenance

Add a note only when it captures a durable convention or a useful project-specific fact that is not already maintained in the CSNG standards. Do not turn this reference into a transcript, a source-code inventory, or a record of superseded implementation details. When a convention changes, update or remove the old guidance rather than preserving contradictory history.
