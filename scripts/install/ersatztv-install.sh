#!/usr/bin/env bash
cs_container_header

# Hardware acceleration
setup_hwaccel

# Application
fetch_and_deploy_gh_release ersatztv ErsatzTV/ErsatzTV prebuild latest \
	/opt/ErsatzTV "*linux-$(arch_resolve x64 arm64).tar.gz"

# FFmpeg
fetch_and_deploy_gh_release ersatztv-ffmpeg ErsatzTV/ErsatzTV-ffmpeg prebuild latest \
	/opt/ErsatzTV-ffmpeg "*-$(arch_resolve linux64 linuxarm64)-gpl-8.1.tar.xz"

chmod +x /opt/ErsatzTV-ffmpeg/bin/*
ln -sfn /opt/ErsatzTV-ffmpeg/bin/ffmpeg /usr/local/bin/ffmpeg
ln -sfn /opt/ErsatzTV-ffmpeg/bin/ffplay /usr/local/bin/ffplay
ln -sfn /opt/ErsatzTV-ffmpeg/bin/ffprobe /usr/local/bin/ffprobe

# Application data
install -d -o ersatztv -g ersatztv -m 0755 /var/lib/ersatztv

# systemd
cat <<- 'EOF' > /etc/systemd/system/ersatztv.service
	[Unit]
	Description=ErsatzTV
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=ersatztv
	Group=ersatztv
	UMask=0002
	Environment=HOME=/var/lib/ersatztv
	WorkingDirectory=/opt/ErsatzTV
	ExecStart=/opt/ErsatzTV/ErsatzTV
	Restart=on-failure
	RestartSec=30
	KillSignal=SIGINT

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now ersatztv

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "ErsatzTV" "http://${LOCAL_IP}:8409"
