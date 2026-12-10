#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install curl sqlite3 libsqlite3-0 libicu-dev \
	libchromaprint-tools mediainfo

# Application
fetch_and_deploy_gh_release lidarr Lidarr/Lidarr prebuild latest \
	/opt/Lidarr "Lidarr.master*linux-core-$(arch_resolve x64 arm64).tar.gz"

# Permissions
mkdir -p /var/lib/lidarr
chown -R lidarr:lidarr /var/lib/lidarr /opt/Lidarr
chmod 0775 /opt/Lidarr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/lidarr.service
	[Unit]
	Description=Lidarr Daemon
	After=network.target

	[Service]
	Type=simple
	User=lidarr
	Group=lidarr
	UMask=0002
	ExecStart=/opt/Lidarr/Lidarr -nobrowser -data=/var/lib/lidarr/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now lidarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Lidarr" "http://${LOCAL_IP}:8686"
