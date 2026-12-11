#!/usr/bin/env bash

# Find the newest CSNG build log directory containing active worker logs.
find_build() {
	local dir newest=""
	local newest_time=0
	local file mtime

	for dir in /tmp/tmp.*; do
		[[ -d "$dir" ]] || continue

		for file in "$dir"/*.log; do
			[[ -f "$file" ]] || continue

			mtime=$(stat -c %Y "$file" 2>/dev/null) || continue
			if ((mtime > newest_time)); then
				newest_time=$mtime
				newest="$dir"
			fi
		done
	done

	printf '%s\n' "$newest"
}

LOGDIR=$(find_build)

if [[ -z "$LOGDIR" ]]; then
	printf 'No build logs found.\n' >&2
	exit 1
fi

shopt -s nullglob
logs=("$LOGDIR"/*.log)

if ((${#logs[@]} == 0)); then
	printf 'No worker logs found in %s\n' "$LOGDIR" >&2
	exit 1
fi

printf 'Monitoring build: %s\n' "$LOGDIR"
printf 'Workers: %s\n\n' "${#logs[@]}"

# Follow all worker logs, including output appended after startup.
exec tail -n 20 -F "${logs[@]}"
