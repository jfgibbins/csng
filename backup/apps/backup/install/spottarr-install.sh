#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install curl tzdata

# Application
fetch_and_deploy_gh_release spottarr Spottarr/Spottarr tarball

# .NET
DOTNET_VERSION="10" setup_dotnet

msg_info "Installing Spottarr .NET SDK 10.0.403"
curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
$STD bash /tmp/dotnet-install.sh \
	--version 10.0.403 \
	--install-dir /usr/lib/dotnet \
	--no-path
rm -f /tmp/dotnet-install.sh
msg_ok "Installed Spottarr .NET SDK 10.0.403"

# Verify SDK selection against global.json
cd /opt/spottarr
dotnet --version

# Build
msg_info "Restoring Spottarr dependencies"
cd /opt/spottarr
$STD dotnet restore src/Spottarr.Web/Spottarr.Web.csproj
msg_ok "Restored Spottarr dependencies"

msg_info "Building Spottarr"
$STD dotnet build src/Spottarr.Web/Spottarr.Web.csproj \
	--no-restore \
	-c Release \
	-p:UseAppHost=false
msg_ok "Built Spottarr"

msg_info "Publishing Spottarr"
$STD dotnet publish src/Spottarr.Web/Spottarr.Web.csproj \
	--no-build \
	-c Release \
	-o /opt/spottarr/publish \
	-p:UseAppHost=false
cp appsettings*.json /opt/spottarr/publish/
msg_ok "Published Spottarr"

# Data
mkdir -p /data
chown -R spottarr:spottarr /data /opt/spottarr

# Environment
cat <<- 'EOF' > /etc/default/spottarr
	ASPNETCORE_HTTP_PORTS=8383
	DOTNET_ENVIRONMENT=Production
EOF

chmod 0644 /etc/default/spottarr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/spottarr.service
	[Unit]
	Description=Spottarr Service
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=exec
	User=spottarr
	Group=spottarr
	EnvironmentFile=/etc/default/spottarr
	WorkingDirectory=/opt/spottarr/publish
	ExecStart=/usr/bin/dotnet Spottarr.Web.dll
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now spottarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Spottarr" "http://${LOCAL_IP}:8383"
