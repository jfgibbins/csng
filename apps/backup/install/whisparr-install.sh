#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install curl sqlite3 libsqlite3-0 libicu-dev

# Application
fetch_and_deploy_gh_release whisparr Whisparr/Whisparr prebuild latest \
	/opt/Whisparr "Whisparr.*.linux-$(arch_resolve x64 arm64).tar.gz"

# Permissions
mkdir -p /var/lib/whisparr
chown -R whisparr:whisparr /var/lib/whisparr /opt/Whisparr
chmod 0775 /opt/Whisparr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/whisparr.service
	[Unit]
	Description=Whisparr Daemon
	After=network.target

	[Service]
	Type=simple
	User=whisparr
	Group=whisparr
	UMask=0002
	ExecStart=/opt/Whisparr/Whisparr -nobrowser -data=/var/lib/whisparr/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now whisparr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Whisparr" "http://${LOCAL_IP}:6969"
msg_custom "🔐" "${YW}" "First-run setup: Configure authentication when prompted in the web interface."
