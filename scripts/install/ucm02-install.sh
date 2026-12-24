#!/usr/bin/env bash
cs_container_header
usermod --home /opt/ucm ucm

if [[ -z "${CSNG_ADMIN_LONG_PASSWORD:-}" ]]; then
	msg_error "CSNG_ADMIN_LONG_PASSWORD is empty; cannot provision the UCM administrator"
	exit 1
fi

install -d -o root -g ucm -m 0750 /etc/ucm
if [[ ! -f /etc/ucm/ucm.env ]]; then
	install -o root -g ucm -m 0640 /dev/null /etc/ucm/ucm.env
fi

# UCM's Debian postinst only creates its default configuration when ucm.env is absent.
# Supply the required first-start settings because this installer creates the file first.
if ! grep -q '^SECRET_KEY=.' /etc/ucm/ucm.env; then
	SECRET_KEY="$(python3 -c 'import secrets; print(secrets.token_hex(32))')"
	if grep -q '^SECRET_KEY=' /etc/ucm/ucm.env; then
		sed -i "s|^SECRET_KEY=.*$|SECRET_KEY=$SECRET_KEY|" /etc/ucm/ucm.env
	else
		printf 'SECRET_KEY=%s\\n' "$SECRET_KEY" >> /etc/ucm/ucm.env
	fi
fi
if ! grep -q '^DATABASE_PATH=.' /etc/ucm/ucm.env; then
	if grep -q '^DATABASE_PATH=' /etc/ucm/ucm.env; then
		sed -i 's|^DATABASE_PATH=.*$|DATABASE_PATH=/opt/ucm/data/ucm.db|' /etc/ucm/ucm.env
	else
		printf '%s\\n' 'DATABASE_PATH=/opt/ucm/data/ucm.db' >> /etc/ucm/ucm.env
	fi
fi

# UCM rejects simultaneous direct and file-based bootstrap passwords.
# Remove any direct password left by an earlier configuration before setting the file source.
sed -i '/^INITIAL_ADMIN_PASSWORD=/d' /etc/ucm/ucm.env
install -o ucm -g ucm -m 0600 /dev/null /etc/ucm/initial-admin-password
printf '%s\n' "$CSNG_ADMIN_LONG_PASSWORD" > /etc/ucm/initial-admin-password

if grep -q '^INITIAL_ADMIN_PASSWORD_FILE=' /etc/ucm/ucm.env; then
	sed -i 's|^INITIAL_ADMIN_PASSWORD_FILE=.*$|INITIAL_ADMIN_PASSWORD_FILE=/etc/ucm/initial-admin-password|' /etc/ucm/ucm.env
else
	printf '%s\n' 'INITIAL_ADMIN_PASSWORD_FILE=/etc/ucm/initial-admin-password' >> /etc/ucm/ucm.env
fi
if grep -q '^INITIAL_ADMIN_USERNAME=' /etc/ucm/ucm.env; then
	sed -i "s|^INITIAL_ADMIN_USERNAME=.*$|INITIAL_ADMIN_USERNAME=$CSNG_ADMIN_USERNAME|" /etc/ucm/ucm.env
else
	printf 'INITIAL_ADMIN_USERNAME=%s\n' "$CSNG_ADMIN_USERNAME" >> /etc/ucm/ucm.env
fi
if grep -q '^INITIAL_ADMIN_EMAIL=' /etc/ucm/ucm.env; then
	sed -i "s|^INITIAL_ADMIN_EMAIL=.*$|INITIAL_ADMIN_EMAIL=$CSNG_ADMIN_EMAIL|" /etc/ucm/ucm.env
else
	printf 'INITIAL_ADMIN_EMAIL=%s\n' "$CSNG_ADMIN_EMAIL" >> /etc/ucm/ucm.env
fi
if grep -q '^HTTPS_PORT=' /etc/ucm/ucm.env; then
	sed -i 's|^HTTPS_PORT=.*$|HTTPS_PORT=443|' /etc/ucm/ucm.env
else
	printf '%s\n' 'HTTPS_PORT=443' >> /etc/ucm/ucm.env
fi

if grep -q '^HTTP_PROTOCOL_PORT=' /etc/ucm/ucm.env; then
	sed -i 's|^HTTP_PROTOCOL_PORT=.*$|HTTP_PROTOCOL_PORT=80|' /etc/ucm/ucm.env
else
	printf '%s\n' 'HTTP_PROTOCOL_PORT=80' >> /etc/ucm/ucm.env
fi

install -d -m 0755 /etc/systemd/system/ucm.service.d
printf '%s\n' '[Service]' 'AmbientCapabilities=CAP_NET_BIND_SERVICE' > /etc/systemd/system/ucm.service.d/port.conf
systemctl daemon-reload

msg_info "Installing UCM with PicoHSM SUNET PKCS#11 proxy access"
usermod --home /opt/ucm ucm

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
cat > /etc/stunnel/pkcs11-proxy.conf <<-EOF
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

cat > /etc/pkcs11/modules/picohsm-proxy.module <<-EOF
	module: ${PROXY_MODULE}
	EOF
chmod 0644 /etc/pkcs11/modules/picohsm-proxy.module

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

# The host-side CT script provisions the existing PSK after container
# creation. Enable the tunnel here; the CT script starts it after pct push.
if [[ -s "$PSK_FILE" ]]; then
	systemctl enable --now stunnel@pkcs11-proxy.service
else
	systemctl enable stunnel@pkcs11-proxy.service
fi

systemctl enable --now -q ucm
systemctl restart ucm

# systemd Type=exec only confirms Gunicorn was executed. Keep the bootstrap
# password available until UCM has finished app/database initialization.
UCM_READY=
for attempt in {1..60}; do
	if timeout 3 /opt/ucm/venv/bin/python -c 'import ssl, urllib.request; urllib.request.urlopen("https://127.0.0.1/health/ready", context=ssl._create_unverified_context(), timeout=2).close()' >/dev/null 2>&1; then
		UCM_READY=1
		break
	fi
	sleep 1
done

if [[ -z "$UCM_READY" ]]; then
	msg_error "UCM did not become ready; retaining the initial administrator password file for the next start"
	exit 1
fi

msg_ok "Configured UCM with PicoHSM SUNET PKCS#11 proxy module"

sed -i '\|^INITIAL_ADMIN_PASSWORD_FILE=/etc/ucm/initial-admin-password$|d' /etc/ucm/ucm.env
rm -f /etc/ucm/initial-admin-password

cs_container_footer
