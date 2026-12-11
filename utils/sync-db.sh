#!/usr/bin/env bash
set -euo pipefail

cd /perf/appdata/vscode/vscode/csng

CTID=691
DB=csng
SCHEMA=db-schema.sql
OUTPUT=db-context.txt

pct exec "$CTID" -- runuser -u postgres -- \
	pg_dump -d "$DB" --schema-only --no-owner --no-privileges >"$SCHEMA"

{
	printf 'Restorable schema SQL: %s\n' "$SCHEMA"

	printf '\n%s\n' '=== DATABASE RELATIONS ==='
	pct exec "$CTID" -- runuser -u postgres -- \
		psql -X -v ON_ERROR_STOP=1 -d "$DB" -P pager=off -c "
			SELECT
				n.nspname AS schema,
				c.relname AS relation,
				CASE c.relkind
					WHEN 'r' THEN 'table'
					WHEN 'p' THEN 'partitioned table'
					WHEN 'v' THEN 'view'
					WHEN 'm' THEN 'materialized view'
					WHEN 'f' THEN 'foreign table'
				END AS type
			FROM pg_class c
			JOIN pg_namespace n ON n.oid = c.relnamespace
			WHERE n.nspname IN ('csng', 'api', 'public')
			  AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
			ORDER BY n.nspname, c.relname;

			SELECT schemaname, viewname, definition
			FROM pg_views
			WHERE schemaname IN ('csng', 'api', 'public')
			ORDER BY schemaname, viewname;
		"

	printf '\n%s\n' '=== TRIGGER DEFINITIONS ==='
	pct exec "$CTID" -- runuser -u postgres -- \
		psql -X -v ON_ERROR_STOP=1 -d "$DB" -P pager=off -c "
			SELECT
				n.nspname AS schema,
				c.relname AS table_name,
				t.tgname AS trigger_name,
				pg_get_triggerdef(t.oid) AS trigger_definition,
				pg_get_functiondef(t.tgfoid) AS function_definition
			FROM pg_trigger t
			JOIN pg_class c ON c.oid = t.tgrelid
			JOIN pg_namespace n ON n.oid = c.relnamespace
			WHERE NOT t.tgisinternal
			  AND n.nspname IN ('csng', 'api', 'public')
			ORDER BY n.nspname, c.relname, t.tgname;
		"

	printf '\n%s\n' '=== CSNG CONFIGURATION DATA ==='
	queries=$(pct exec "$CTID" -- runuser -u postgres -- \
		psql -X -A -t -v ON_ERROR_STOP=1 -d "$DB" -c "
			SELECT format('SELECT * FROM %I.%I;', schemaname, tablename)
			FROM pg_tables
			WHERE schemaname = 'csng'
			ORDER BY tablename;
		")

	while IFS= read -r query; do
		[[ -n "$query" ]] || continue
		printf '\n--- %s ---\n' "$query"
		pct exec "$CTID" -- runuser -u postgres -- \
			psql -X -v ON_ERROR_STOP=1 -d "$DB" -P pager=off -c "$query"
	done <<<"$queries"
} >"$OUTPUT"

git add "$SCHEMA" "$OUTPUT"

if ! git diff --cached --quiet; then
	git commit -m "Update database schema and context"
	git push
else
	printf 'Database schema and context unchanged; nothing to push.\n'
fi
