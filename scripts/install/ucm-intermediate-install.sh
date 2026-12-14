#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM with PicoHSM proxy-ng PKCS#11 access"

pkg_install curl ca-certificates opensc p11-kit p11-kit-modules

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

# Install the matching v0.3.1 client shim from the same verified release
# bundle used by the HSM daemon.
PROXY_ARCHIVE="/tmp/pkcs11-proxy-ng-v0.3.1-x86_64-unknown-linux-gnu.tar.gz"
PROXY_TMP="$(mktemp -d)"
trap 'rm -rf "$PROXY_TMP" "$PROXY_ARCHIVE"' EXIT

curl -fL --retry 3 -o "$PROXY_ARCHIVE" \
	https://github.com/mingulov/pkcs11-proxy-ng/releases/download/v0.3.1/pkcs11-proxy-ng-v0.3.1-x86_64-unknown-linux-gnu.tar.gz
echo "7ada1520a9d5252598e5be04e2431937a9aaf6168f85b3c1ff5f0287f56b6d45  $PROXY_ARCHIVE" | sha256sum -c -
tar -xzf "$PROXY_ARCHIVE" -C "$PROXY_TMP" --strip-components=1
install -d -m 0755 /usr/local/lib/pkcs11-proxy-ng
install -o root -g root -m 0755 \
	"$PROXY_TMP/lib/pkcs11/libpkcs11_proxy_ng_shim.so" \
	/usr/local/lib/pkcs11-proxy-ng/libpkcs11_proxy_ng_shim.so

UCM_HOME="$(getent passwd ucm | cut -d: -f6)"
[[ "$UCM_HOME" == "/opt/ucm" ]] || {
	msg_error "Unexpected UCM service home: $UCM_HOME"
	exit 1
}

install -d -m 0755 /etc/pkcs11/modules
install -d -o root -g ucm -m 0750 /etc/pkcs11-proxy-ng/tls

cat >/etc/pkcs11/modules/picohsm-proxy.module <<'EOF'
module: /usr/local/lib/pkcs11-proxy-ng/libpkcs11_proxy_ng_shim.so
EOF
chmod 0644 /etc/pkcs11/modules/picohsm-proxy.module

[[ -f /etc/ucm/ucm.env ]] || {
	msg_error "UCM environment file was not created: /etc/ucm/ucm.env"
	exit 1
}

# Replace these settings on reinstall without disturbing unrelated UCM
# configuration. The stack provisions the referenced files after both CTs
# and the HSM VM have been built.
for key in PKCS11_PROXY_ENDPOINT PKCS11_PROXY_TLS_CA_CERT PKCS11_PROXY_TLS_CLIENT_CERT PKCS11_PROXY_TLS_CLIENT_KEY; do
	sed -i "/^${key}=/d" /etc/ucm/ucm.env
done
cat >>/etc/ucm/ucm.env <<'EOF'
PKCS11_PROXY_ENDPOINT=https://10.0.4.90:7512
PKCS11_PROXY_TLS_CA_CERT=/etc/pkcs11-proxy-ng/tls/ca.crt
PKCS11_PROXY_TLS_CLIENT_CERT=/etc/pkcs11-proxy-ng/tls/client.crt
PKCS11_PROXY_TLS_CLIENT_KEY=/etc/pkcs11-proxy-ng/tls/client.key
EOF

systemctl enable --now ucm
systemctl restart ucm

msg_ok "Configured UCM Intermediate CA PKCS#11 proxy module"

UCM_PASSWORD_FILE="/opt/ucm/data/initial-admin-password"
for ((i = 0; i < 10; i++)); do
	[[ -s "$UCM_PASSWORD_FILE" ]] && break
	sleep 1
done

if [[ -s "$UCM_PASSWORD_FILE" ]]; then
	UCM_PASSWORD="$(< "$UCM_PASSWORD_FILE")"
	msg_custom "🔑" "${BL}" "Initial administrator password"
	msg_custom "📋" "${GN}" "$UCM_PASSWORD"
else
	msg_custom "ℹ️" "${BL}" "Initial administrator password file not present (UCM may already be initialized)"
fi

cs_container_footer
