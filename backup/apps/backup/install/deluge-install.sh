#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install deluged deluge-web

# Directories
mkdir -p /var/lib/deluge /storage/data/torrents
chown -R deluge:deluge /var/lib/deluge

# Systemd
cat <<- 'EOF' > /etc/systemd/system/deluged.service
	[Unit]
	Description=Deluge BitTorrent Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=deluge
	Group=deluge
	UMask=0002
	Environment=HOME=/var/lib/deluge
	ExecStart=/usr/bin/deluged -d -c /var/lib/deluge
	TimeoutStopSec=30
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

cat <<- 'EOF' > /etc/systemd/system/deluge-web.service
	[Unit]
	Description=Deluge Web UI
	After=deluged.service
	Requires=deluged.service

	[Service]
	Type=simple
	User=deluge
	Group=deluge
	UMask=0002
	Environment=HOME=/var/lib/deluge
	ExecStart=/usr/bin/deluge-web -d -c /var/lib/deluge
	TimeoutStopSec=30
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now deluged deluge-web

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Deluge" "http://${LOCAL_IP}:8112"
msg_custom "🔐" "${YW}" "Username: admin"
msg_custom "🔑" "${YW}" "Password: deluge"
