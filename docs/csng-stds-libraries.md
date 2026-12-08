# CSNG Naming Standards

> **Status: Placeholder.** Conventions below are topics to formalize, not a complete approved specification.

## Scope

Define naming conventions for globals, locals, functions, private helpers, constants, backend-specific symbols, and generic interfaces.

## Topics to settle

- Uppercase names for globals and library-defined values (for example, `PG_SERVICE`, `DB_BACKEND`).
- Lowercase names for local variables.
- Public function naming (for example, `pg_install`, `pg_configure`).
- Private/helper naming and visual grouping (for example, `pg_configure__network`).
- Generic `DB_*` names versus backend-specific `PG_*`, `MARIA_*`, `MYSQL_*`, and `SQLITE_*` names.
- Prefixes for constants, defaults, paths, ports, and package lists.
- Naming of files, libraries, and configuration artifacts.

## Agreed examples

- `PG_*` identifies PostgreSQL-specific globals.
- `DB_*` is reserved for generic database abstraction values.
- Local working variables use lowercase names.

## Open decisions

Record unresolved naming questions here as they arise. Promote only agreed conventions into the normative section.
