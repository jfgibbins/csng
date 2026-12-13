#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM and PKCS#11 dependencies"

pkg_install \
	curl \
	ca-certificates \
	python3-venv \
	python3-pip \
	python3-pkcs11 \
	openssh-client \
	opensc \
	p11-kit \
	p11-kit-modules

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

UCM_HOME="$(getent passwd ucm | cut -d: -f6)"
[[ "$UCM_HOME" == "/opt/ucm" ]] || {
	msg_error "Unexpected UCM service home: $UCM_HOME"
	exit 1
}

# The application directory is root-owned; the service account needs traversal
# to reach its own SSH configuration under /opt/ucm/.ssh.
chmod o+x /opt/ucm
install -d -o ucm -g ucm -m 700 "$UCM_HOME/.ssh"

if [[ ! -s "$UCM_HOME/.ssh/id_ed25519" ]]; then
	runuser -u ucm -- ssh-keygen -q -t ed25519 -N "" \
		-f "$UCM_HOME/.ssh/id_ed25519" -C "ucm@ucm"
fi

chown ucm:ucm "$UCM_HOME/.ssh/id_ed25519" "$UCM_HOME/.ssh/id_ed25519.pub"
chmod 600 "$UCM_HOME/.ssh/id_ed25519"
chmod 644 "$UCM_HOME/.ssh/id_ed25519.pub"

PICOHSM_HOST="10.0.4.99"
PICOHSM_HOSTKEY_FINGERPRINT="SHA256:sd7SKCdmlfVLUAKKPBnKOYVOmzQgAfAx0YgTbhzxOhM"
KNOWN_HOSTS="$UCM_HOME/.ssh/known_hosts"
KNOWN_HOSTS_TMP="$(mktemp)"

if ! ssh-keyscan -T 5 -t ed25519 "$PICOHSM_HOST" >"$KNOWN_HOSTS_TMP" 2>/dev/null ||
	[[ ! -s "$KNOWN_HOSTS_TMP" ]]; then
	rm -f "$KNOWN_HOSTS_TMP"
	msg_error "Unable to retrieve the PicoHSM SSH host key at $PICOHSM_HOST"
	exit 1
fi

HOSTKEY_FINGERPRINT="$(ssh-keygen -lf "$KNOWN_HOSTS_TMP" | awk 'NR == 1 {print $2}')"
if [[ "$HOSTKEY_FINGERPRINT" != "$PICOHSM_HOSTKEY_FINGERPRINT" ]]; then
	rm -f "$KNOWN_HOSTS_TMP"
	msg_error "PicoHSM SSH host key fingerprint mismatch: $HOSTKEY_FINGERPRINT"
	exit 1
fi

install -o ucm -g ucm -m 600 "$KNOWN_HOSTS_TMP" "$KNOWN_HOSTS"
rm -f "$KNOWN_HOSTS_TMP"

# If the UCM container's root SSH key is already authorized on PicoHSM,
# use it to install the dedicated service-account key without manual copying.
UCM_PUBLIC_KEY="$(cat "$UCM_HOME/.ssh/id_ed25519.pub")"
if [[ -s /root/.ssh/id_ed25519 ]] && \
	ssh -T -oBatchMode=yes -oIdentitiesOnly=yes \
		-oIdentityFile=/root/.ssh/id_ed25519 \
		-oUserKnownHostsFile="$KNOWN_HOSTS" \
		-oStrictHostKeyChecking=yes \
		"root@$PICOHSM_HOST" true 2>/dev/null; then
	printf '%s\n' "$UCM_PUBLIC_KEY" | \
		ssh -T -oBatchMode=yes -oIdentitiesOnly=yes \
			-oIdentityFile=/root/.ssh/id_ed25519 \
			-oUserKnownHostsFile="$KNOWN_HOSTS" \
			-oStrictHostKeyChecking=yes \
			"root@$PICOHSM_HOST" \
			'IFS= read -r key; install -d -m 700 /root/.ssh; touch /root/.ssh/authorized_keys; chmod 600 /root/.ssh/authorized_keys; grep -qxF "$key" /root/.ssh/authorized_keys || printf "%s\\n" "$key" >>/root/.ssh/authorized_keys'
fi

install -d -m 755 /etc/pkcs11/modules
cat >/etc/pkcs11/modules/picohsm.module <<'EOF'
module: opensc-pkcs11.so
remote: |ssh -T -oBatchMode=yes -oIdentitiesOnly=yes -i /opt/ucm/.ssh/id_ed25519 -oUserKnownHostsFile=/opt/ucm/.ssh/known_hosts -oStrictHostKeyChecking=yes root@10.0.4.99 p11-kit remote /usr/lib/x86_64-linux-gnu/pkcs11/opensc-pkcs11.so
critical: yes
EOF
chmod 644 /etc/pkcs11/modules/picohsm.module

systemctl enable --now ucm
systemctl restart ucm

msg_ok "Configured remote PicoHSM PKCS#11 access"

if runuser -u ucm -- pkcs11-tool \
	--module /usr/lib/x86_64-linux-gnu/p11-kit-proxy.so -L; then
	msg_ok "UCM service account can discover the PicoHSM token"
else
	msg_custom "🔑" "${BL}" "Authorize this public key in /root/.ssh/authorized_keys on picohsm (CT 499)"
	cat "$UCM_HOME/.ssh/id_ed25519.pub"
fi

msg_custom "🌐" "${BL}" "Application URL"
msg_url "🔐" "UCM" "https://ucm.greywolfe.org:8443"

msg_custom "👤" "${BL}" "Administrator username"
msg_custom "⚙️" "${GN}" "admin"

UCM_PASSWORD_FILE="/opt/ucm/data/initial-admin-password"

for ((i = 0; i < 10; i++)); do
	[[ -s "$UCM_PASSWORD_FILE" ]] && break
	sleep 1
done

if [[ -s "$UCM_PASSWORD_FILE" ]]; then
	UCM_PASSWORD=$(< "$UCM_PASSWORD_FILE")
	msg_custom "🔑" "${BL}" "Initial administrator password"
	msg_custom "📋" "${GN}" "$UCM_PASSWORD"
else
	msg_error "Timed out waiting for initial administrator password file"
fi

cs_container_footer
