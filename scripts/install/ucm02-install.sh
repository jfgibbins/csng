#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM with PicoHSM SUNET PKCS#11 proxy access"

pkg_install curl ca-certificates opensc p11-kit p11-kit-modules libpkcs11-proxy0 stunnel4

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

UCM_HOME="$(getent passwd ucm | cut -d: -f6)"
[[ "$UCM_HOME" == "/opt/ucm" ]] || {
	msg_error "Unexpected UCM service home: $UCM_HOME"
	exit 1
}

PROXY_MODULE="$(dpkg-query -L libpkcs11-proxy0 | awk '/\/libpkcs11-proxy\.so([.][0-9]+)*$/ && !found {print; found=1}' || true)"
[[ -n "$PROXY_MODULE" && -s "$PROXY_MODULE" ]] || {
	msg_error "SUNET PKCS#11 proxy module was not installed"
	exit 1
}

PSK_FILE="/etc/stunnel/ucm-intermediate.psk"

install -d -m 0755 /etc/stunnel /etc/pkcs11/modules

# The stack provisions the existing bootstrap PSK after both CTs are built.
# Never generate, replace, or rewrite this identity key.
cat > /etc/stunnel/pkcs11-proxy.conf << EOF
foreground = yes
client = yes

[pkcs11-proxy]
accept = 127.0.0.1:2345
connect = picohsm.greywolfe.gw:2345
PSKsecrets = ${PSK_FILE}
PSKidentity = ucm-intermediate
sslVersionMin = TLSv1.3
EOF
chmod 0644 /etc/stunnel/pkcs11-proxy.conf

cat > /etc/pkcs11/modules/picohsm-proxy.module << EOF
module: ${PROXY_MODULE}
EOF
chmod 0644 /etc/pkcs11/modules/picohsm-proxy.module

[[ -f /etc/ucm/ucm.env ]] || {
	msg_error "UCM environment file was not created: /etc/ucm/ucm.env"
	exit 1
}

<<<<<<< HEAD
# Set only the proxy socket consumed by the current SUNET PKCS#11 client.
# Leave every other existing UCM environment setting untouched.
if grep -q '^PKCS11_PROXY_SOCKET=' /etc/ucm/ucm.env; then
	sed -i 's|^PKCS11_PROXY_SOCKET=.*$|PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345|' /etc/ucm/ucm.env
else
	printf '%s\n' 'PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345' >> /etc/ucm/ucm.env
fi
=======
for key in \
	PKCS11_PROXY_ENDPOINT \
	PKCS11_PROXY_TLS_CA_CERT \
	PKCS11_PROXY_TLS_CLIENT_CERT \
	PKCS11_PROXY_TLS_CLIENT_KEY \
	PKCS11_CLIENT_CONFIG \
	PKCS11_PROXY_SOCKET; do
	sed -i "/^${key}=/d" /etc/ucm/ucm.env
done

printf '%s\n' \
	'PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345' \
	>> /etc/ucm/ucm.env

# The host-side CT script installs the existing bootstrap PSK before this
# installer runs. Preserve it and start the configured tunnel.
chmod 0600 "$PSK_FILE"
systemctl enable --now stunnel@pkcs11-proxy.service
>>>>>>> 930eb673c9ef095e8fd01c5d93876035e64856ba

# The client PSK must be provisioned before this installer can complete.
# It is the existing identity key shared with the PicoHSM; never generate a
# replacement here.
[[ -s "$PSK_FILE" ]] || {
	msg_error "Required PicoHSM client PSK is missing: $PSK_FILE"
	exit 1
}
chmod 0600 "$PSK_FILE"
systemctl enable --now stunnel@pkcs11-proxy.service

systemctl enable --now ucm
systemctl restart ucm

msg_ok "Configured UCM with PicoHSM SUNET PKCS#11 proxy module"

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
