#!/usr/bin/env bash
set -Eeuo pipefail

LIB_DIR="${CSNG_LIB_DIR:-${1:-./lib}}"

if [[ ! -d "$LIB_DIR" ]]; then
	echo "ERROR: Library directory not found: $LIB_DIR" >&2
	exit 1
fi

LIB_DIR="$(realpath "$LIB_DIR")"

printf 'CSNG LIBRARY SOURCE-ORDER AUDIT\n'
printf 'Directory: %s\n' "$LIB_DIR"

while IFS= read -r -d '' file; do
	output="$(
		awk '
		{
			line = $0

			# Ignore blank lines and comments.
			if (line ~ /^[[:space:]]*$/ || line ~ /^[[:space:]]*#/)
				next

			# Ignore closing braces and indented lines.
			if (line ~ /^[[:space:]]*\}/ || line ~ /^[[:space:]]/)
				next

			# Identify function declarations.
			if (line ~ /^function[[:space:]]+[[:alnum:]_]+[[:space:]]*\(\)[[:space:]]*\{/ ||
				line ~ /^[[:alnum:]_-]+[[:space:]]*\(\)[[:space:]]*\{/) {
				name = line
				sub(/^function[[:space:]]+/, "", name)
				sub(/[[:space:]]*\(\).*/, "", name)

				functions[name] = NR
				next
			}

			# Identify exported functions.
			if (line ~ /^export[[:space:]]+-f[[:space:]]/) {
				sub(/^export[[:space:]]+-f[[:space:]]+/, "", line)
				gsub(/[[:space:]]+/, " ", line)

				count = split(line, names, " ")
				for (i = 1; i <= count; i++)
					exported[names[i]] = 1
			}
		}

		END {
			for (name in functions) {
				if (exported[name])
					printf "%5d  FUNCTION  %s [EXPORTED]\n", functions[name], name
				else
					printf "%5d  FUNCTION  %s\n", functions[name], name
			}
		}
		' "$file" | sort -n
	)"

	if [[ -n "$output" ]]; then
		printf '\n%s\n' "${file#"$LIB_DIR"/}"
		printf '%s\n' '------------------------------------------------------------'
		printf '%s\n' "$output"
	fi

done < <(find "$LIB_DIR" -type f -name '*.lib' -print0 | sort -z)

printf '\n%s\n' '============================================================'
printf 'AUDIT COMPLETE\n'
