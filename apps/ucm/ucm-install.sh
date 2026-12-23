usermod --home /opt/ucm ucm

INITIAL_ADMIN_PASSWORD="${CSNG_ADMIN_LONG_PASSWORD}"
# HTTPS_PORT="443"

msg_info "Installing UCM with PicoHSM SUNET PKCS#11 proxy access"
# pkg_install curl ca-certificates

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

UCM_HOME="$(getent passwd ucm | cut -d: -f6)"
[[ "$UCM_HOME" == "/opt/ucm" ]] || {
	msg_error "Unexpected UCM service home: $UCM_HOME"
	exit 1
}

[[ -f /etc/ucm/ucm.env ]] || {
	msg_error "UCM environment file was not created: /etc/ucm/ucm.env"
	exit 1
}

# Preserve the database encryption key UCM is already using on first install.
# machine_derived_key() returns the exact fallback key for this instance; once
# saved in ucm.env it remains stable when the container machine-id changes.
if ! grep -q '^UCM_DB_ENCRYPTION_KEY=.' /etc/ucm/ucm.env; then
	DB_ENCRYPTION_KEY="$(cd /opt/ucm/backend && /opt/ucm/venv/bin/python -c 'from utils.encryption import machine_derived_key; print(machine_derived_key().decode())')" || {
		msg_error "Could not obtain UCM's initial database encryption key"
		exit 1
	}
	[[ -n "$DB_ENCRYPTION_KEY" ]] || {
		msg_error "UCM returned an empty database encryption key"
		exit 1
	}
	if grep -q '^UCM_DB_ENCRYPTION_KEY=' /etc/ucm/ucm.env; then
		sed -i "s|^UCM_DB_ENCRYPTION_KEY=.*$|UCM_DB_ENCRYPTION_KEY=$DB_ENCRYPTION_KEY|" /etc/ucm/ucm.env
	else
		printf 'UCM_DB_ENCRYPTION_KEY=%s\n' "$DB_ENCRYPTION_KEY" >> /etc/ucm/ucm.env
	fi
fi

if grep -q '^UCM_REQUIRE_DB_ENCRYPTION_KEY=' /etc/ucm/ucm.env; then
	sed -i 's|^UCM_REQUIRE_DB_ENCRYPTION_KEY=.*$|UCM_REQUIRE_DB_ENCRYPTION_KEY=true|' /etc/ucm/ucm.env
else
	printf '%s\n' 'UCM_REQUIRE_DB_ENCRYPTION_KEY=true' >> /etc/ucm/ucm.env
fi

# Set only the proxy socket consumed by the current SUNET PKCS#11 client.
# Leave every other existing UCM environment setting untouched.
if grep -q '^PKCS11_PROXY_SOCKET=' /etc/ucm/ucm.env; then
	sed -i 's|^PKCS11_PROXY_SOCKET=.*$|PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345|' /etc/ucm/ucm.env
else
	printf '%s\n' 'PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345' >> /etc/ucm/ucm.env
fi

systemctl enable --now -q ucm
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
