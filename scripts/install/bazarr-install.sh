#!/usr/bin/env bash
cs_container_header

# Dependencies
setup_ffmpeg

# Python
export UV_PYTHON_INSTALL_DIR=/opt/bazarr/python
install -d -m 0755 "$UV_PYTHON_INSTALL_DIR"
PYTHON_VERSION="3.12" setup_uv

# Application
fetch_and_deploy_gh_release bazarr morpheus65535/bazarr prebuild latest /opt/bazarr bazarr.zip

# Application data
install -d -o bazarr -g bazarr -m 0755 /var/lib/bazarr
install -d -o bazarr -g bazarr -m 0755 /opt/bazarr/bin

chmod 0755 /opt/bazarr

# Python dependencies
sed -i.bak 's/--only-binary=Pillow//g' /opt/bazarr/requirements.txt

# Python virtual environment
uv venv --clear /opt/bazarr/venv --python 3.12

uv pip install \
	-r /opt/bazarr/requirements.txt \
	--python /opt/bazarr/venv/bin/python3

uv pip install psycopg2-binary \
	--python /opt/bazarr/venv/bin/python3

# systemd
cat <<- 'EOF' > /etc/systemd/system/bazarr.service
	[Unit]
	Description=Bazarr
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=bazarr
	Group=bazarr
	UMask=0002
	Environment=HOME=/var/lib/bazarr
	WorkingDirectory=/opt/bazarr
	ExecStart=/opt/bazarr/venv/bin/python3 /opt/bazarr/bazarr.py --no-update -c /var/lib/bazarr
	Restart=on-failure
	RestartSec=5
	KillSignal=SIGINT
	TimeoutStopSec=20

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now bazarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Bazarr" "http://${LOCAL_IP}:6767"
