#!/usr/bin/env bash
set -Eeuo pipefail

LIB_DIR="${CSNG_LIB_DIR:-${1:-./lib}}"

if [[ ! -d "$LIB_DIR" ]]; then
	echo "ERROR: Library directory not found: $LIB_DIR" >&2
	exit 1
fi

LIB_DIR="$(realpath "$LIB_DIR")"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

DEFINITIONS="$TMP_DIR/definitions"
REFERENCES="$TMP_DIR/references"
EXPORTS="$TMP_DIR/exports"
WRAPPERS="$TMP_DIR/wrappers"

touch "$DEFINITIONS" "$REFERENCES" "$EXPORTS" "$WRAPPERS"

printf 'CSNG LIBRARY SOURCE-ORDER AUDIT\n'
printf 'Directory: %s\n' "$LIB_DIR"

# ==============================================================================
# PASS 1: Discover function definitions
# ==============================================================================

while IFS= read -r -d '' file; do
	awk '
		function trim(s) {
			sub(/^[[:space:]]+/, "", s)
			sub(/[[:space:]]+$/, "", s)
			return s
		}

		{
			line = $0
			sub(/[[:space:]]*#.*/, "", line)
			line = trim(line)

			if (match(line, /^function[[:space:]]+[[:alnum:]_]+[[:space:]]*\(?/) ||
			    match(line, /^[[:alnum:]_]+[[:space:]]*\(\)[[:space:]]*\{/)) {
				name = line

				if (name ~ /^function[[:space:]]+/) {
					sub(/^function[[:space:]]+/, "", name)
					sub(/[[:space:]]*\(?$/, "", name)
				} else {
					sub(/[[:space:]]*\(\).*/, "", name)
				}

				if (name ~ /^[[:alnum:]_]+$/)
					printf "%s\t%s\t%d\n", name, FILENAME, NR
			}
		}
	' "$file" | sed "s|$LIB_DIR/||g" >> "$DEFINITIONS"
done < <(find "$LIB_DIR" -type f \( -name '*.lib' -o -name 'core.func' \) -print0 | sort -z)

# ==============================================================================
# PASS 2: Source-order inventory, exports, references and wrappers
# ==============================================================================

while IFS= read -r -d '' file; do
	relative_file="${file#"$LIB_DIR"/}"

	awk -v file="$relative_file" \
		-v definitions="$DEFINITIONS" \
		-v references="$REFERENCES" \
		-v exports="$EXPORTS" \
		-v wrappers="$WRAPPERS" '

		function trim(s) {
			sub(/^[[:space:]]+/, "", s)
			sub(/[[:space:]]+$/, "", s)
			return s
		}

		function strip_comment(s) {
			# Preserve quoted strings; this is a lightweight inventory,
			# not a complete Bash parser.
			return s
		}

		function function_name(line, name) {
			name = trim(line)

			if (name ~ /^function[[:space:]]+/) {
				sub(/^function[[:space:]]+/, "", name)
				sub(/[[:space:]]*\(?$/, "", name)
			} else {
				sub(/[[:space:]]*\(\).*/, "", name)
			}

			return name
		}

		function record_reference(caller, name, line_number) {
			if (name in known && name != caller) {
				printf "%s\t%s\t%d\t%s\t%d\n", \
					caller, file, line_number, name, def_line[name] \
					>> references
			}
		}

		function record_export(name, line_number) {
			if (name in known)
				printf "%s\t%s\t%d\n", name, file, line_number >> exports
		}

		BEGIN {
			while ((getline definition < definitions) > 0) {
				split(definition, fields, "\t")
				name = fields[1]

				if (!(name in known)) {
					known[name] = 1
					def_line[name] = fields[3]
				}
			}
			close(definitions)

			current_function = ""
			function_depth = 0
			brace_depth = 0
			in_heredoc = 0
		}

		{
			line = $0
			trimmed = trim(line)

			if (trimmed == "")
				next

			if (trimmed ~ /^#/)
				next

			# Skip heredoc bodies.
			if (in_heredoc) {
				if (trimmed == heredoc_delimiter)
					in_heredoc = 0
				next
			}

			# Detect heredoc delimiters.
			if (match(line, /<<-?[[:space:]]*["'\'']?[[:alnum:]_]+/)) {
				heredoc = substr(line, RSTART, RLENGTH)
				sub(/^<<-?[[:space:]]*["'\'']?/, "", heredoc)
				sub(/["'\'']?$/, "", heredoc)
				heredoc_delimiter = heredoc
				in_heredoc = 1
			}

			# Function declaration.
			if (trimmed ~ /^function[[:space:]]+[[:alnum:]_]+/ ||
			    trimmed ~ /^[[:alnum:]_]+[[:space:]]*\(\)[[:space:]]*\{/) {

				name = function_name(trimmed)
				printf "%5d  FUNCTION  %s\n", NR, name

				if (current_function != "")
					next

				current_function = name

				# Handle one-line function definitions.
				if (trimmed ~ /\}[[:space:]]*$/) {
					current_function = ""
					next
				}

				brace_depth = 1
				next
			}

			# Track nested braces while inside a function.
			if (current_function != "") {
				open_count = gsub(/\{/, "{", line)
				close_count = gsub(/\}/, "}", line)
				brace_depth += open_count - close_count

				if (trimmed ~ /^export[[:space:]]+-f[[:space:]]+/) {
					export_line = trimmed
					sub(/^export[[:space:]]+-f[[:space:]]+/, "", export_line)
					count = split(export_line, names, /[[:space:]]+/)
					for (i = 1; i <= count; i++)
						record_export(names[i], NR)
				}

				for (name in known) {
					pattern = "(^|[^[:alnum:]_$])" name "([[:space:]]|$|[;|&()])"

					if (line ~ pattern && line !~ ("^[[:space:]]*" name "[[:space:]]*\\(\\)"))
						record_reference(current_function, name, NR)
				}

				if (brace_depth <= 0) {
					current_function = ""
					brace_depth = 0
				}
				next
			}

			# Source-time commands.
			if (trimmed !~ /^}/)
				printf "%5d  COMMAND   %s\n", NR, trimmed

			# Function exports.
			if (trimmed ~ /^export[[:space:]]+-f[[:space:]]+/) {
				export_line = trimmed
				sub(/^export[[:space:]]+-f[[:space:]]+/, "", export_line)
				count = split(export_line, names, /[[:space:]]+/)

				for (i = 1; i <= count; i++)
					record_export(names[i], NR)
			}

			# Source-time references.
			for (name in known) {
				pattern = "(^|[^[:alnum:]_$])" name "([[:space:]]|$|[;|&()])"

				if (trimmed ~ pattern && trimmed !~ ("^[[:space:]]*" name "[[:space:]]*\\(\\)"))
					printf "@SOURCE@\t%s\t%d\t%s\t%d\n", \
						file, NR, name, def_line[name] >> references
			}

			# Record CSNG wrapper declarations.
			if (trimmed ~ /^csng_wrap_function[[:space:]]+/) {
				wrapped = trimmed
				sub(/^csng_wrap_function[[:space:]]+/, "", wrapped)
				gsub(/["'\'']/, "", wrapped)
				printf "%s\t%s\t%d\n", wrapped, file, NR >> wrappers
			}
		}
	' "$file"

done < <(find "$LIB_DIR" -type f \( -name '*.lib' -o -name 'core.func' \) -print0 | sort -z)

# ==============================================================================
# PASS 3: Function dependency map
# ==============================================================================

printf '\n\n============================================================\n'
printf 'FUNCTION DEPENDENCY MAP\n'
printf '============================================================\n'

while IFS=$'\t' read -r function library definition_line; do
	[[ -n "$function" ]] || continue

	printf '\nFUNCTION: %s\n' "$function"
	printf '  Defined: %s:%s\n' "$library" "$definition_line"

	calls="$(
		awk -F '\t' -v name="$function" '
			$1 == name {
				printf "    %s:%s -> %s\n", $2, $3, $4
			}
		' "$REFERENCES"
	)"

	if [[ -n "$calls" ]]; then
		printf '  Calls:\n%s\n' "$calls"
	else
		printf '  Calls: (none detected)\n'
	fi

	callers="$(
		awk -F '\t' -v name="$function" '
			$4 == name && $1 != "@SOURCE@" {
				printf "    %s (%s:%s)\n", $1, $2, $3
			}
		' "$REFERENCES"
	)"

	if [[ -n "$callers" ]]; then
		printf '  Called by:\n%s\n' "$callers"
	else
		printf '  Called by: (none detected)\n'
	fi

	source_calls="$(
		awk -F '\t' -v name="$function" '
			$4 == name && $1 == "@SOURCE@" {
				printf "    %s:%s\n", $2, $3
			}
		' "$REFERENCES"
	)"

	if [[ -n "$source_calls" ]]; then
		printf '  Source-time references:\n%s\n' "$source_calls"
	fi

	exported="$(
		awk -F '\t' -v name="$function" '
			$1 == name {
				printf "    %s:%s\n", $2, $3
			}
		' "$EXPORTS"
	)"

	if [[ -n "$exported" ]]; then
		printf '  Exported:\n%s\n' "$exported"
	fi

	wrapped="$(
		awk -F '\t' -v name="$function" '
			$1 == name {
				printf "    cs_original_%s (%s:%s)\n", name, $2, $3
			}
		' "$WRAPPERS"
	)"

	if [[ -n "$wrapped" ]]; then
		printf '  Wrapped original:\n%s\n' "$wrapped"
	fi

done < "$DEFINITIONS"

# ==============================================================================
# PASS 4: Source-time function references
# ==============================================================================

printf '\n============================================================\n'
printf 'SOURCE-TIME FUNCTION REFERENCES\n'
printf '============================================================\n'

awk -F '\t' '
	$1 == "@SOURCE@" {
		printf "%s:%s -> %s (defined line %s)\n", \
			$2, $3, $4, $5
		found = 1
	}
	END {
		if (!found)
			print "(none detected)"
	}
' "$REFERENCES"

# ==============================================================================
# PASS 5: Wrapper inventory
# ==============================================================================

printf '\n============================================================\n'
printf 'FUNCTION WRAPPERS\n'
printf '============================================================\n'

if [[ -s "$WRAPPERS" ]]; then
	while IFS=$'\t' read -r function library line; do
		printf '%s:%s -> %s -> cs_original_%s\n' \
			"$library" "$line" "$function" "$function"
	done < "$WRAPPERS"
else
	printf '(none detected)\n'
fi

printf '\n============================================================\n'
printf 'AUDIT COMPLETE\n'
