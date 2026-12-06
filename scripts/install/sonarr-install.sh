#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install sqlite3 libicu-dev

# Application
fetch_and_deploy_gh_release Sonarr Sonarr/Sonarr prebuild latest \
	/opt/Sonarr "Sonarr.main.*.linux-$(arch_resolve x64 arm64).tar.gz" "v4."

# Permissions
mkdir -p /var/lib/sonarr
chown -R sonarr:sonarr /var/lib/sonarr /opt/Sonarr
chmod 0755 /opt/Sonarr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/sonarr.service
	[Unit]
	Description=Sonarr Daemon
	After=network.target

	[Service]
	Type=simple
	User=sonarr
	Group=sonarr
	UMask=0002
	ExecStart=/opt/Sonarr/Sonarr -nobrowser -data=/var/lib/sonarr/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now sonarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Sonarr" "http://${LOCAL_IP}:8989"
