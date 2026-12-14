#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM with PicoHSM proxy-ng PKCS#11 access"

pkg_install curl ca-certificates opensc p11-kit p11-kit-modules

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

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
