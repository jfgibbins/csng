#!/usr/bin/env bash
cs_container_header

# Application
fetch_and_deploy_gh_release nzbfast nzbfast/nzbfast prebuild latest /opt/nzbfast \
	"nzbfast-*-linux-$(arch_resolve x64 arm64).tar.gz"

chmod +x /opt/nzbfast/nzbfast

# Configuration
mkdir -p /var/lib/nzbfast
chown -R nzbfast:nzbfast /var/lib/nzbfast

# Systemd
cat <<- 'EOF' > /etc/systemd/system/nzbfast.service
	[Unit]
	Description=nzbFast
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=simple
	User=nzbfast
	Group=nzbfast
	WorkingDirectory=/var/lib/nzbfast
	Environment=HOME=/var/lib/nzbfast
	Environment=NZBFAST_CONFIG=/var/lib/nzbfast
	Environment=NZBFAST_OUT=/storage/data/usenet
	ExecStart=/opt/nzbfast/nzbfast serve --bind 0.0.0.0
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now nzbfast

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "nzbFast" "http://${LOCAL_IP}:6789"
