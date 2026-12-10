#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install \
	ffmpeg \
	libatk1.0-0t64 \
	libatk-bridge2.0-0t64 \
	libcairo-gobject2 \
	libcairo2 \
	libdbus-glib-1-2 \
	libfontconfig1 \
	libfreetype6 \
	libgdk-pixbuf-2.0-0 \
	libglib2.0-0t64 \
	libgtk-3-0t64 \
	libpango-1.0-0 \
	libpangocairo-1.0-0 \
	libpangoft2-1.0-0 \
	libx11-6 \
	libx11-xcb1 \
	libxcb-shm0 \
	libxcb1 \
	libxcomposite1 \
	libxcursor1 \
	libxdamage1 \
	libxext6 \
	libxfixes3 \
	libxi6 \
	libxrender1 \
	libxt6 \
	libxtst6 \
	xvfb \
	fonts-noto-color-emoji \
	fonts-unifont \
	xfonts-cyrillic \
	xfonts-scalable \
	fonts-liberation \
	fonts-ipafont-gothic \
	fonts-wqy-zenhei \
	fonts-tlwg-loma-otf

# Application
fetch_and_deploy_gh_release Byparr ThePhaseless/Byparr tarball latest /opt/Byparr

UV_PROJECT_DIR=/opt/Byparr setup_uv

cd /opt/Byparr

chown -R byparr:byparr /opt/Byparr /var/lib/byparr

runuser -u byparr -- env HOME=/var/lib/byparr \
	/usr/local/bin/uv sync --link-mode copy

# Fetch the browser as the service account
runuser -u byparr -- env HOME=/var/lib/byparr \
	/usr/local/bin/uv run python -m invisible_playwright fetch

# Install any additional dependencies required by Playwright
uv run playwright install-deps firefox

# Systemd
cat > /etc/systemd/system/byparr.service <<- EOF
	[Unit]
	Description=Byparr Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=byparr
	Group=byparr
	WorkingDirectory=/opt/Byparr
	Environment=HOME=/var/lib/byparr
	Environment=PORT=8191
	ExecStart=/usr/local/bin/uv run --no-sync main.py
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now byparr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Byparr" "http://${LOCAL_IP}:8191"
