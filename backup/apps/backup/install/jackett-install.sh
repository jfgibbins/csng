#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install

# Application
fetch_and_deploy_gh_release jackett Jackett/Jackett prebuild latest /opt/Jackett \
	"Jackett.Binaries.LinuxAMDx64.tar.gz"

# Permissions
mkdir -p /var/lib/jackett
chown -R jackett:jackett /var/lib/jackett /opt/Jackett

# Systemd
cat <<- 'EOF' > /etc/systemd/system/jackett.service
	[Unit]
	Description=Jackett Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=jackett
	Group=jackett
	UMask=0002
	Environment=HOME=/var/lib/jackett
	Environment=XDG_CONFIG_HOME=/var/lib/jackett
	WorkingDirectory=/opt/Jackett
	ExecStart=/opt/Jackett/jackett --NoRestart
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now jackett

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Jackett" "http://${LOCAL_IP}:9117"
