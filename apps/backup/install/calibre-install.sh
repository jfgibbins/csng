#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install \
	build-essential \
	python3 \
	python3-dev \
	libldap2-dev \
	libsasl2-dev \
	libssl-dev \
	imagemagick \
	libpango-1.0-0 \
	libharfbuzz0b \
	libpangoft2-1.0-0 \
	fonts-liberation \
	calibre

# Application
fetch_and_deploy_gh_release calibreweb janeczku/calibre-web prebuild latest \
	/opt/calibre-web 'calibreweb*.tar.gz'

# Python environment
setup_uv

msg_info "Installing Calibre-Web dependencies"
cd /opt/calibre-web
$STD uv venv
$STD uv pip install --python /opt/calibre-web/.venv/bin/python \
	--no-cache-dir --upgrade pip setuptools wheel
$STD uv pip install --python /opt/calibre-web/.venv/bin/python \
	--no-cache-dir .
msg_ok "Installed Calibre-Web dependencies"

# Directories
mkdir -p /etc/calibre-web /library

# Initialize library
if [[ ! -f /library/metadata.db ]]; then
	msg_info "Creating Calibre library"
	$STD calibredb list --with-library /library
	msg_ok "Created Calibre library"
fi

# Ownership
chown -R calibre:calibre \
	/opt/calibre-web \
	/etc/calibre-web \
	/library

# Systemd
cat <<- 'EOF' > /etc/systemd/system/calibre-web.service
	[Unit]
	Description=Calibre-Web Service
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=simple
	User=calibre
	Group=calibre
	Environment=HOME=/etc/calibre-web
	WorkingDirectory=/opt/calibre-web
	ExecStart=/opt/calibre-web/.venv/bin/cps -p /etc/calibre-web/app.db
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now calibre-web

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Calibre-Web" "http://${LOCAL_IP}:8083"
