# CSNG database definitions

These files are the editable, repeatable source for rebuilding the CSNG database from an empty database and applying the current configuration.

Run from the repository root, in numeric order:

```bash
for file in csng-edit/[0-9][0-9]-*.sql; do
    psql -v ON_ERROR_STOP=1 -d csng -f "$file" || exit
done
```

Create the PostgreSQL database itself before running the files. The database role used to run them must be allowed to create schemas, tables, functions, triggers and (in 05) the `web_anon` role if it does not already exist.

## File groups

- **01–05** establish the environment schema, entity schema, relationships, database behavior and API views.
- **11–13** maintain central inventories: users, groups/memberships and shared directories.
- **21** defines containers and their app/tag assignments.
- **30** defines apps and their package, account and appdata requirements.

All seed files use stable natural keys (names/labels) rather than requiring hand-entered identity values. The OS identity is resolved by `(os, version, build)`; identity columns generate their own values.

These files are additive/upserting definitions. They do not delete records merely because a record is absent from a seed list. For a deliberate removal, remove the relevant relationship or disable the record explicitly.

The current live database has one container definition (`request`) and ten app definitions. The inventory files reproduce the current data captured in the live database context. Deployment defaults and storage-template mappings are intentionally left empty because the live database has no rows for them.

The SQL is designed to be re-runnable against the current schema. `CREATE TABLE IF NOT EXISTS` is not a general schema migration mechanism: future structural changes should be added as explicit, ordered migration/setup files in 01–10 and tested against both a fresh database and the existing database.
