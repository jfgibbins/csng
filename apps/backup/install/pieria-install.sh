#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install build-essential

# Application
fetch_and_deploy_gh_release pieria pieria-art/Pieria tarball

# Python
msg_info "Installing Python 3.11"
export UV_PYTHON_INSTALL_DIR=/opt/pieria/python
uv python install 3.11
msg_ok "Installed Python 3.11"

# Virtual environment
msg_info "Creating Python virtual environment"
rm -rf /opt/pieria/.venv
uv venv /opt/pieria/.venv --python 3.11
msg_ok "Created Python virtual environment"

# Dependencies
msg_info "Installing Pieria dependencies"
uv pip install \
	--python /opt/pieria/.venv/bin/python \
	-r /opt/pieria/requirements.txt
msg_ok "Installed Pieria dependencies"

# Persistent storage
mkdir -p /opt/pieria/data/Artwork
chown -R pieria:pieria /opt/pieria/data
chown -R pieria:pieria /opt/pieria

# Environment
cat <<- 'EOF' > /etc/default/pieria
	ARTWORK_ROOT=/opt/pieria/data/Artwork
EOF

chmod 0644 /etc/default/pieria

# Systemd
cat <<- 'EOF' > /etc/systemd/system/pieria.service
	[Unit]
	Description=Pieria Art Display Server
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=exec
	User=pieria
	Group=pieria
	EnvironmentFile=/etc/default/pieria
	Environment=SD_MIGRATIONS_DONE=1
	WorkingDirectory=/opt/pieria
	ExecStartPre=/opt/pieria/.venv/bin/python -m core.restore_boot
	ExecStart=/opt/pieria/.venv/bin/uvicorn app:app --host 0.0.0.0 --port 8000 --workers 4
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now pieria

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Pieria" "http://${LOCAL_IP}:8000"
