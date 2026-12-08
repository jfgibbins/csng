for file in /etc/pve/lxc/*.conf; do
	[[ -f "$file" ]] || continue
	awk -F': ' -v id="${file##*/}" '
		/^hostname:/ { name=$2 }
		/^tags:/ { tags=$2 }
		END {
			sub(/\.conf$/, "", id)
			printf "%-6s %-28s %s\n", id, name, tags
		}
	' "$file"
done
