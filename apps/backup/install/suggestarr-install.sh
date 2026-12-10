#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install build-essential

# Python and Node.js
export UV_PYTHON_INSTALL_DIR=/opt/uv/python
PYTHON_VERSION="3.13" setup_uv
NODE_VERSION="22" setup_nodejs

# Application
fetch_and_deploy_gh_release suggestarr giuseppe99barchetta/SuggestArr tarball
chown -R suggestarr:suggestarr /opt/suggestarr /opt/suggestarr_data

# Frontend
msg_info "Building SuggestArr frontend"
cd /opt/suggestarr/client
$STD npm ci
$STD npm run build

mkdir -p /opt/suggestarr/static
cp -r /opt/suggestarr/client/dist/* /opt/suggestarr/static/
cp -r /opt/suggestarr/client/node_modules/swagger-ui-dist /opt/suggestarr/static/swagger-ui
msg_ok "Built SuggestArr frontend"

# Python environment
msg_info "Setting up Python environment"
cd /opt/suggestarr
$STD uv venv --python 3.12 /opt/suggestarr/.venv
$STD uv pip install \
	--python /opt/suggestarr/.venv \
	-r /opt/suggestarr/api_service/requirements.txt
msg_ok "Set up Python environment"

# Environment
cat <<- 'EOF' > /opt/suggestarr.env
	SUGGESTARR_PORT=5000
	LOG_LEVEL=info
	CONFIG_DIR=/opt/suggestarr_data
EOF

chmod 0600 /opt/suggestarr.env
mkdir -p /opt/suggestarr_data

# Systemd
cat <<- 'EOF' > /etc/systemd/system/suggestarr.service
	[Unit]
	Description=SuggestArr
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=simple
	User=suggestarr
	Group=suggestarr
	WorkingDirectory=/opt/suggestarr
	EnvironmentFile=/opt/suggestarr.env
	ExecStart=/opt/suggestarr/.venv/bin/uvicorn api_service.app:asgi_app --host 0.0.0.0 --port 5000 --log-level info
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now suggestarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "SuggestArr" "http://${LOCAL_IP}:5000"
