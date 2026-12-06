#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install curl jq sqlite3 tar

# Application
arch="$(arch_resolve x64 arm64)"
release="$(curl -fsSL https://api.github.com/repos/Prowlarr/Prowlarr/releases/latest)"
url="$(jq -r --arg arch "$arch" \
	'.assets[] | select(.name | endswith(".linux-core-" + $arch + ".tar.gz")) | .browser_download_url' \
	<<< "$release")"

if [[ -z "$url" ]]; then
	msg_error "Unable to find Prowlarr Linux archive for ${arch}"
	exit 1
fi

archive="$(mktemp)"
trap 'rm -f "$archive"' EXIT

curl -fL --retry 3 --retry-delay 2 "$url" -o "$archive"
tar -tzf "$archive" > /dev/null

mkdir -p /opt
tar -xzf "$archive" -C /opt

[[ -x /opt/Prowlarr/Prowlarr ]] || {
	msg_error "Prowlarr executable not found after extraction"
	exit 1
}

# Permissions
mkdir -p /var/lib/prowlarr
chown -R prowlarr:prowlarr /var/lib/prowlarr /opt/Prowlarr

# Systemd
cat <<- 'EOF' > /etc/systemd/system/prowlarr.service
	[Unit]
	Description=Prowlarr Daemon
	After=network-online.target
	Wants=network-online.target

	[Service]
	Type=simple
	User=prowlarr
	Group=prowlarr
	UMask=0002
	WorkingDirectory=/opt/Prowlarr
	ExecStart=/opt/Prowlarr/Prowlarr -nobrowser -data=/var/lib/prowlarr/
	TimeoutStopSec=20
	KillMode=process
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now prowlarr

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Prowlarr" "http://${LOCAL_IP}:9696"
