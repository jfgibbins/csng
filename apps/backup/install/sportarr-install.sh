#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install sqlite3 libicu-dev

# Application
fetch_and_deploy_gh_release sportarr Sportarr/Sportarr prebuild latest \
	/opt/sportarr "Sportarr-linux-$(arch_resolve x64 arm64)-*.tar.gz"

# Data
mkdir -p /opt/sportarr-data/config
chown -R sportarr:sportarr /opt/sportarr /opt/sportarr-data

# Environment
cat <<- 'EOF' > /opt/sportarr/.env
	Sportarr__DataPath="/opt/sportarr-data/config"
	ASPNETCORE_URLS="http://*:1867"
	ASPNETCORE_ENVIRONMENT="Production"
	DOTNET_CLI_TELEMETRY_OPTOUT=1
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false
EOF

chmod 0640 /opt/sportarr/.env
chown root:sportarr /opt/sportarr/.env

# Systemd
cat <<- 'EOF' > /etc/systemd/system/sportarr.service
	[Unit]
	Description=Sportarr Service
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=simple
	User=sportarr
	Group=sportarr
	WorkingDirectory=/opt/sportarr
	EnvironmentFile=/opt/sportarr/.env
	ExecStart=/opt/sportarr/Sportarr
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now sportarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Sportarr" "http://${LOCAL_IP}:1867"
