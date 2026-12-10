#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install sqlite3 libicu-dev

# Application
fetch_and_deploy_gh_release whisparr-eros Whisparr/Whisparr-Eros prebuild latest /opt/Whisparr-Eros \
	"Whisparr.eros.*.linux-$(arch_resolve x64 arm64).tar.gz"

# Permissions
mkdir -p /var/lib/whisparr-eros
chown -R whisparr-eros:whisparr-eros \
	/var/lib/whisparr-eros /opt/Whisparr-Eros
chmod 0775 /opt/Whisparr-Eros

# Systemd
cat <<- 'EOF' > /etc/systemd/system/whisparr-eros.service
	[Unit]
	Description=Whisparr Eros Daemon
	After=network.target

	[Service]
	Type=simple
	User=whisparr-eros
	Group=whisparr-eros
	UMask=0002
	ExecStart=/opt/Whisparr-Eros/Whisparr -nobrowser -data=/var/lib/whisparr-eros/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now whisparr-eros

# Initial credentials
WHISPARR_LOG=/var/lib/whisparr-eros/logs/whisparr.txt

for _ in {1..60}; do
	WHISPARR_PASS="$(
		sed -n "s/.*created 'whisparr' with the password: //p" \
			"$WHISPARR_LOG" 2> /dev/null | tail -n1
	)"
	[[ -n "$WHISPARR_PASS" ]] && break
	sleep 2
done

if [[ -n "$WHISPARR_PASS" ]]; then
	install -m 600 /dev/null /root/whisparr-eros.creds
	printf 'Username: whisparr\nPassword: %s\n' "$WHISPARR_PASS" \
		> /root/whisparr-eros.creds
else
	msg_error "Could not retrieve the initial Whisparr Eros password."
fi

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Whisparr Eros" "http://${LOCAL_IP}:6969"

if [[ -n "$WHISPARR_PASS" ]]; then
	msg_custom "🔐" "${YW}" "Username: whisparr"
	msg_custom "🔑" "${YW}" "Password: ${WHISPARR_PASS}"
	msg_custom "📋" "${CL}" "Credentials saved to /root/whisparr-eros.creds"
fi
