#!/usr/bin/env bash
cs_container_header

# Dependencies
apt install -y libicu-dev

# Application
GH_INCLUDE_PRERELEASE=1 fetch_and_deploy_gh_release \
	listenarr Listenarrs/Listenarr prebuild latest \
	/opt/listenarr "listenarr-*-linux-x64.zip"

# Application data
install -d -o listenarr -g listenarr -m 0755 /opt/listenarr_data

ln -sfn /opt/listenarr/wwwroot /opt/listenarr_data/wwwroot

chown -R listenarr:listenarr /opt/listenarr_data

# systemd
cat <<- 'EOF' > /etc/systemd/system/listenarr.service
	[Unit]
	Description=Listenarr
	After=network.target

	[Service]
	Type=simple
	User=listenarr
	Group=listenarr
	UMask=0002
	WorkingDirectory=/opt/listenarr
	Environment=LISTENARR_CONTENT_ROOT=/opt/listenarr_data
	ExecStart=/opt/listenarr/Listenarr.Api
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now listenarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Listenarr" "http://${LOCAL_IP}:4545"
