#!/usr/bin/env bash
cs_container_header

# Hardware acceleration
setup_hwaccel

# Application
fetch_and_deploy_gh_release tunarr chrisbenincasa/tunarr prebuild latest \
	/opt/tunarr "*linux-$(arch_resolve x64 arm64).tar.gz"

# FFmpeg
fetch_and_deploy_gh_release ersatztv-ffmpeg ErsatzTV/ErsatzTV-ffmpeg prebuild latest \
	/opt/ErsatzTV-ffmpeg "*-linux$(arch_resolve 64 arm64)-gpl-*.tar.xz"

chmod +x /opt/ErsatzTV-ffmpeg/bin/*
ln -sfn /opt/ErsatzTV-ffmpeg/bin/ffmpeg /usr/bin/ffmpeg
ln -sfn /opt/ErsatzTV-ffmpeg/bin/ffprobe /usr/bin/ffprobe

# Application data
install -d -o tunarr -g tunarr -m 0755 /var/lib/tunarr
install -d -o tunarr -g tunarr -m 0750 \
	/var/lib/tunarr/.local/share/tunarr

# systemd
cat << 'EOF' > /etc/systemd/system/tunarr.service
[Unit]
Description=Tunarr Service
After=multi-user.target

[Service]
Type=simple
User=root
Environment=HOME=/var/lib/tunarr
WorkingDirectory=/opt/tunarr
ExecStart=/opt/tunarr/tunarr
Restart=always
RestartSec=30

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now tunarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Tunarr" "http://${LOCAL_IP}:8000"
