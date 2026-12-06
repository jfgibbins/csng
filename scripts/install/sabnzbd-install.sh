#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install par2 unrar 7zip

setup_uv

# Application
fetch_and_deploy_gh_release sabnzbd sabnzbd/sabnzbd tarball

# Python environment
msg_info "Setting up SABnzbd Python environment"
cd /opt/sabnzbd
$STD uv venv --python "$(command -v python3)" .venv
$STD uv pip install \
	--python /opt/sabnzbd/.venv/bin/python \
	--no-deps \
	-r requirements.txt
msg_ok "Set up SABnzbd Python environment"

# Configuration
mkdir -p /var/lib/sabnzbd
chown -R sabnzbd:sabnzbd /var/lib/sabnzbd

# Systemd
cat <<- 'EOF' > /etc/systemd/system/sabnzbd.service
	[Unit]
	Description=SABnzbd
	Wants=network-online.target
	After=network-online.target

	[Service]
	Type=simple
	User=sabnzbd
	Group=sabnzbd
	WorkingDirectory=/opt/sabnzbd
	Environment=PYTHONIOENCODING=utf-8
	ExecStart=/opt/sabnzbd/.venv/bin/python -OO /opt/sabnzbd/SABnzbd.py --config-file /var/lib/sabnzbd/sabnzbd.ini --server 0.0.0.0:8080 --browser 0 --disable-file-log --logging 1
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now sabnzbd

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "SABnzbd" "http://${LOCAL_IP}:8080"
