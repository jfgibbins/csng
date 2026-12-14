#!/usr/bin/env bash

ucm_proxy_ng_install() {
	local role="$1"
	local ip="$2"
	local ucm_home password_file key value

	msg_info "Installing UCM with PicoHSM proxy-ng PKCS#11 access"

	pkg_install curl ca-certificates opensc p11-kit p11-kit-modules

	fetch_and_deploy_gh_release \
		"ucm" \
		"NeySlim/ultimate-ca-manager" \
		"binary"

	ucm_home="$(getent passwd ucm | cut -d: -f6)"
	[[ "$ucm_home" == "/opt/ucm" ]] || {
		msg_error "Unexpected UCM service home: $ucm_home"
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
	cat >>/etc/ucm/ucm.env <<EOF
PKCS11_PROXY_ENDPOINT=https://${ip}:7512
PKCS11_PROXY_TLS_CA_CERT=/etc/pkcs11-proxy-ng/tls/ca.crt
PKCS11_PROXY_TLS_CLIENT_CERT=/etc/pkcs11-proxy-ng/tls/client.crt
PKCS11_PROXY_TLS_CLIENT_KEY=/etc/pkcs11-proxy-ng/tls/client.key
EOF

	systemctl enable --now ucm
	systemctl restart ucm

	msg_ok "Configured UCM PKCS#11 proxy module for ${role}"

	password_file="/opt/ucm/data/initial-admin-password"
	for ((i = 0; i < 10; i++)); do
		[[ -s "$password_file" ]] && break
		sleep 1
	done

	if [[ -s "$password_file" ]]; then
		password="$(< "$password_file")"
		msg_custom "🔑" "${BL}" "Initial administrator password"
		msg_custom "📋" "${GN}" "$password"
	else
		msg_custom "ℹ️" "${BL}" "Initial administrator password file not present (UCM may already be initialized)"
	fi
}
