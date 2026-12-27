#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install build-essential ca-certificates curl dbus-x11 fonts-liberation \
	jq libasound2t64 libdrm2 libffi-dev libgbm1 libglib2.0-0t64 \
	libgtk-3-0t64 libnss3 libssl-dev libx11-xcb1 libxrandr2 libxss1 \
	libxtst6 tzdata unzip xauth xdg-utils xvfb

# Python and Node.js
export UV_PYTHON_INSTALL_DIR=/opt/uv/python
PYTHON_VERSION="3.12" setup_uv
NODE_VERSION="22" setup_nodejs

# Application
fetch_and_deploy_gh_release "listsync" "Woahai321/list-sync" "tarball"

# Python dependencies
cd /opt/listsync
$STD uv venv --python 3.12 .venv
$STD uv pip install \
	--python .venv/bin/python \
	-r requirements.txt \
	-r api_requirements.txt

# Chrome and ChromeDriver
msg_info "Installing Chrome for Testing"

chrome_json="$(curl -fsSL \
	https://googlechromelabs.github.io/chrome-for-testing/last-known-good-versions-with-downloads.json)"

chrome_url="$(jq -r '.channels.Stable.downloads.chrome[] | select(.platform == "linux64") | .url' <<< "$chrome_json")"
driver_url="$(jq -r '.channels.Stable.downloads.chromedriver[] | select(.platform == "linux64") | .url' <<< "$chrome_json")"

curl -fsSL "$chrome_url" -o /tmp/chrome.zip
unzip -q /tmp/chrome.zip -d /opt
mv /opt/chrome-linux64 /opt/chrome
ln -sf /opt/chrome/chrome /usr/bin/google-chrome

curl -fsSL "$driver_url" -o /tmp/chromedriver.zip
unzip -q /tmp/chromedriver.zip -d /opt
install -m 0755 /opt/chromedriver-linux64/chromedriver /usr/local/bin/chromedriver

rm -rf /tmp/chrome.zip /tmp/chromedriver.zip /opt/chromedriver-linux64

google-chrome --version
chromedriver --version

msg_ok "Installed Chrome and ChromeDriver"

# Frontend dependencies and build
msg_info "Installing ListSync frontend"
cd /opt/listsync/listsync-nuxt
$STD npm ci
msg_ok "Installed ListSync frontend dependencies"

msg_info "Building ListSync dashboard"
export NUXT_PUBLIC_API_URL="http://${LOCAL_IP}:4222"
$STD npm run build
unset NUXT_PUBLIC_API_URL
msg_ok "Built ListSync dashboard"

# Permissions
chown -R listsync:listsync /opt/listsync

# Xvfb
cat <<- 'EOF' > /etc/systemd/system/listsync-xvfb.service
	[Unit]
	Description=ListSync Virtual Display
	After=network.target

	[Service]
	Type=simple
	ExecStart=/usr/bin/Xvfb :99 -screen 0 1024x768x24 -ac +extension GLX +render -noreset
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

# Core sync service
cat <<- 'EOF' > /etc/systemd/system/listsync-core.service
	[Unit]
	Description=ListSync Core Sync Service
	Wants=network-online.target
	Requires=listsync-xvfb.service
	After=network-online.target listsync-xvfb.service

	[Service]
	Type=simple
	User=listsync
	Group=listsync
	WorkingDirectory=/opt/listsync
	Environment=PYTHONPATH=/opt/listsync
	Environment=PYTHONUNBUFFERED=1
	Environment=TZ=America/Detroit
	Environment=DISPLAY=:99
	Environment=NO_SANDBOX=1
	Environment=CHROME_BIN=/usr/bin/google-chrome
	Environment=CHROME_DRIVER_PATH=/usr/local/bin/chromedriver
	Environment=SELENIUM_DRIVER_PATH=/usr/local/bin/chromedriver
	ExecStart=/opt/listsync/.venv/bin/python -m list_sync
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

# FastAPI backend
cat << EOF > /etc/systemd/system/listsync-api.service
[Unit]
Description=ListSync FastAPI Backend
Wants=network-online.target
Requires=listsync-core.service
After=network-online.target listsync-core.service

[Service]
Type=simple
User=listsync
Group=listsync
WorkingDirectory=/opt/listsync
Environment=PYTHONPATH=/opt/listsync
Environment=PYTHONUNBUFFERED=1
Environment=TZ=America/Detroit
Environment=RUNNING_IN_DOCKER=true
Environment=CORS_ALLOWED_ORIGINS=http://${LOCAL_IP}:3222,http://127.0.0.1:3222,http://localhost:3222
ExecStartPre=/bin/bash -c 'until test -s /opt/listsync/data/list_sync.db; do sleep 1; done'
ExecStart=/opt/listsync/.venv/bin/python start_api.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Nuxt frontend
cat << EOF > /etc/systemd/system/listsync-web.service
[Unit]
Description=ListSync Web Dashboard
Wants=network-online.target
Requires=listsync-api.service
After=network-online.target listsync-api.service

[Service]
Type=simple
User=listsync
Group=listsync
WorkingDirectory=/opt/listsync/listsync-nuxt
Environment=NODE_ENV=production
Environment=HOST=0.0.0.0
Environment=PORT=3222
Environment=NUXT_PUBLIC_API_URL=http://${LOCAL_IP}:4222
ExecStart=/usr/bin/node .output/server/index.mjs
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now \
	listsync-xvfb \
	listsync-core \
	listsync-api \
	listsync-web

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URLs"
msg_url "🌐" "ListSync" "http://${LOCAL_IP}:3222"
msg_url "🌐" "API Docs" "http://${LOCAL_IP}:4222/docs"
