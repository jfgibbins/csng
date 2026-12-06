#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install build-essential python3-setuptools

# Application
fetch_and_deploy_gh_release seerr seerr-team/seerr tarball

# Node.js and pnpm
NODE_VERSION="22" NODE_MODULE="pnpm@10.24.0" setup_nodejs

# Build
msg_info "Installing Seerr dependencies"
cd /opt/seerr
export CYPRESS_INSTALL_BINARY=0
$STD pnpm install --frozen-lockfile
msg_ok "Installed Seerr dependencies"

msg_info "Building Seerr"
export NODE_OPTIONS="--max-old-space-size=3072"
$STD pnpm build
unset NODE_OPTIONS
msg_ok "Built Seerr"

# Ownership
chown -R seerr:seerr /opt/seerr

# Environment
cat <<- 'EOF' > /etc/seerr/seerr.conf
	PORT=5055
	HOST=0.0.0.0
EOF

chmod 0644 /etc/seerr/seerr.conf

# Systemd
cat <<- 'EOF' > /etc/systemd/system/seerr.service
	[Unit]
	Description=Seerr Service
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=exec
	User=seerr
	Group=seerr
	EnvironmentFile=/etc/seerr/seerr.conf
	Environment=NODE_ENV=production
	WorkingDirectory=/opt/seerr
	ExecStart=/usr/bin/node dist/index.js
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now seerr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Seerr" "http://${LOCAL_IP}:5055"
