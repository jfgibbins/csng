#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install

# Application
fetch_and_deploy_gh_release autobrr autobrr/autobrr prebuild latest /opt/autobrr \
	"autobrr_*_linux_x86_64.tar.gz"

# Permissions
mkdir -p /var/lib/autobrr
chown -R autobrr:autobrr /var/lib/autobrr /opt/autobrr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/autobrr.service
	[Unit]
	Description=Autobrr Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=autobrr
	Group=autobrr
	UMask=0002
	WorkingDirectory=/var/lib/autobrr
	ExecStart=/opt/autobrr/autobrr --config=/var/lib/autobrr/
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now autobrr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Autobrr" "http://${LOCAL_IP}:7474"
