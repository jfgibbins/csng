#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM with OTPKI PKCS#11 proxy access"

pkg_install curl ca-certificates opensc p11-kit p11-kit-modules

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

# Install OTPKI's native PKCS#11 client. Keep the existing module pathname
# because UCM's persisted PKCS#11 provider configuration may reference it.
PROXY_CLIENT="/tmp/pkcs11-proxy-client_linux_amd64.so"
curl -fL --retry 3 -o "$PROXY_CLIENT" \
	https://github.com/otpki/pkcs11/releases/download/v0.1.8/pkcs11-proxy-client_linux_amd64.so
echo "61ffc6e81fceb4fb1ba585f3155517d54da46f0cbe87a47183b7ef568996a745  $PROXY_CLIENT" | sha256sum -c -
install -d -m 0755 /usr/local/lib/pkcs11-proxy-ng
install -o root -g root -m 0755 "$PROXY_CLIENT" \
	/usr/local/lib/pkcs11-proxy-ng/libpkcs11_proxy_ng_shim.so
rm -f "$PROXY_CLIENT"

UCM_HOME="$(getent passwd ucm | cut -d: -f6)"
[[ "$UCM_HOME" == "/opt/ucm" ]] || {
	msg_error "Unexpected UCM service home: $UCM_HOME"
	exit 1
}

install -d -m 0755 /etc/pkcs11/modules /etc/pkcs11-proxy
install -d -o root -g ucm -m 0750 /etc/pkcs11-proxy/tls

cat >/etc/pkcs11/modules/picohsm-proxy.module <<'EOF'
module: /usr/local/lib/pkcs11-proxy-ng/libpkcs11_proxy_ng_shim.so
EOF
chmod 0644 /etc/pkcs11/modules/picohsm-proxy.module

cat >/etc/pkcs11-proxy/client.yaml <<'EOF'
endpoint: "10.0.4.90:9443"
route: "hsm"
revision: "v1"
ca_file: "/etc/pkcs11-proxy/tls/ca.crt"
cert_file: "/etc/pkcs11-proxy/tls/client.crt"
key_file: "/etc/pkcs11-proxy/tls/client.key"
timeout_seconds: 60
insecure: false
EOF
chmod 0644 /etc/pkcs11-proxy/client.yaml

[[ -f /etc/ucm/ucm.env ]] || {
	msg_error "UCM environment file was not created: /etc/ucm/ucm.env"
	exit 1
}

# The stack provisions the referenced mTLS files after both CTs and the HSM VM
# have been built. PKCS11_CLIENT_CONFIG is consumed by OTPKI's native module.
for key in PKCS11_PROXY_ENDPOINT PKCS11_PROXY_TLS_CA_CERT PKCS11_PROXY_TLS_CLIENT_CERT PKCS11_PROXY_TLS_CLIENT_KEY PKCS11_CLIENT_CONFIG; do
	sed -i "/^${key}=/d" /etc/ucm/ucm.env
done
printf '%s\n' 'PKCS11_CLIENT_CONFIG=/etc/pkcs11-proxy/client.yaml' >>/etc/ucm/ucm.env

systemctl enable --now ucm
systemctl restart ucm

msg_ok "Configured UCM Intermediate CA with OTPKI PKCS#11 proxy module"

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
