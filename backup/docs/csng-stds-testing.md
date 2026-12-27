# CSNG Database Standards

> **Status: Placeholder.** Initial direction is agreed; the full generic contract remains to be designed.

## Scope

Define the generic database interface and the responsibilities/capabilities of PostgreSQL, MariaDB, MySQL, and SQLite backends.

## Intended library layout

- `db.lib` — generic contract, common operations, and backend dispatch.
- `postgres.lib` — PostgreSQL implementation.
- `maria.lib` — MariaDB implementation.
- `mysql.lib` — MySQL implementation.
- `sqlite.lib` — SQLite implementation.

## Topics to settle

- Generic `DB_*` values versus backend-specific globals.
- Backend selection and dispatch conventions.
- Common operations such as executing SQL files, executing statements, querying, connection tests, backups, and restores.
- Backend-specific arguments and SQL dialect differences.
- Capability reporting: supported, unsupported by the backend, or not yet implemented.
- SQLite's file-based model and filesystem permissions versus server-side users/roles.
- Database, user/role, privilege, extension, migration, backup, and restore operations.
- Host-side mount preparation versus CT-side database operations.
- Version reporting and compatibility checks owned by the application that has the requirement.

## Agreed principles

- `DB_*` is reserved for generic abstraction values.
- Backend-specific values use prefixes such as `PG_*`, `MARIA_*`, `MYSQL_*`, and `SQLITE_*`.
- PostgreSQL reports its actual server version; a consumer such as PostgREST owns its own minimum-version requirement.
- Generic operations must report whether a backend supports an operation or whether its implementation is still missing.
- Common interfaces do not imply identical SQL syntax or identical backend capabilities.
