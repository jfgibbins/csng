#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install qbittorrent-nox

# Directories
mkdir -p /var/lib/qbittorrent /storage/data/torrents
chown -R qbittorrent:qbittorrent /var/lib/qbittorrent

# Systemd
cat <<- 'EOF' > /etc/systemd/system/qbittorrent.service
	[Unit]
	Description=qBittorrent-nox
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=qbittorrent
	Group=qbittorrent
	UMask=0002
	Environment=HOME=/var/lib/qbittorrent
	ExecStart=/usr/bin/qbittorrent-nox --webui-port=8080 --confirm-legal-notice
	TimeoutStopSec=30
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now qbittorrent

# Initial credentials
for _ in {1..30}; do
	QBITTORRENT_PASS="$(
		journalctl -u qbittorrent -b --no-pager 2> /dev/null |
			sed -n 's/.*temporary password is provided for this session: //p' |
			tail -n1
	)"
	[[ -n "$QBITTORRENT_PASS" ]] && break
	sleep 2
done

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "qBittorrent" "http://${LOCAL_IP}:8080"
msg_custom "🔐" "${YW}" "Username: admin"

if [[ -n "$QBITTORRENT_PASS" ]]; then
	msg_custom "🔑" "${YW}" "Password: ${QBITTORRENT_PASS}"
fi
