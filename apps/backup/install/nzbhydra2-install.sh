#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install \
	libfreetype6 \
	python3 \
	unzip

# Application
fetch_and_deploy_gh_release nzbhydra2 theotherp/nzbhydra2 prebuild latest /opt/nzbhydra2 \
	"nzbhydra2-*-amd64-linux.zip"

# Permissions
mkdir -p /var/lib/nzbhydra2
chown -R nzbhydra2:nzbhydra2 /opt/nzbhydra2 /var/lib/nzbhydra2
chmod 0755 /opt/nzbhydra2/nzbhydra2wrapperPy3.py

# Systemd
cat <<- 'EOF' > /etc/systemd/system/nzbhydra2.service
	[Unit]
	Description=NZBHydra2 Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=nzbhydra2
	Group=nzbhydra2
	UMask=0002
	Environment=HOME=/var/lib/nzbhydra2
	WorkingDirectory=/opt/nzbhydra2
	ExecStart=/usr/bin/python3 /opt/nzbhydra2/nzbhydra2wrapperPy3.py --nobrowser
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now nzbhydra2

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "NZBHydra2" "http://${LOCAL_IP}:5076"
