#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install sqlite3 libicu-dev

# Application
fetch_and_deploy_gh_release Radarr Radarr/Radarr prebuild latest \
	/opt/Radarr "Radarr.master*linux-core-$(arch_resolve x64 arm64).tar.gz"

# Permissions
mkdir -p /var/lib/radarr
chown -R radarr:radarr /var/lib/radarr /opt/Radarr
chmod 0755 /opt/Radarr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/radarr.service
	[Unit]
	Description=Radarr Daemon
	After=network.target

	[Service]
	Type=simple
	User=radarr
	Group=radarr
	UMask=0002
	ExecStart=/opt/Radarr/Radarr -nobrowser -data=/var/lib/radarr/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now radarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Radarr" "http://${LOCAL_IP}:7878"
