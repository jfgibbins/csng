TEMPLATE="/guest/images/template/cache/ubuntu-24.04-standard_24.04-2_amd64.tar.zst"
WORK="$(mktemp -d)"
NEW="${TEMPLATE}.new"

# Preserve the original template
cp -a "$TEMPLATE" "${TEMPLATE}.original"

# Extract the template
zstd -dc "$TEMPLATE" |
	tar --numeric-owner --same-owner --same-permissions \
		--xattrs --acls -xpf - -C "$WORK"

# Change Ubuntu archive sources from HTTP to HTTPS
sed -i \
	's|^URIs: http://archive.ubuntu.com/ubuntu$|URIs: https://archive.ubuntu.com/ubuntu|' \
	"$WORK/etc/apt/sources.list.d/ubuntu.sources"

# Verify the change
cat "$WORK/etc/apt/sources.list.d/ubuntu.sources"

# Rebuild the compressed template
tar --numeric-owner --xattrs --acls -cpf - -C "$WORK" . |
	zstd -T0 -19 -o "$NEW"

# Replace the cached template
mv "$NEW" "$TEMPLATE"

rm -rf "$WORK"
