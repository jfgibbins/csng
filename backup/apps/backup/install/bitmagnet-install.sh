#!/usr/bin/env bash
cs_container_header

# Dependencies
pkg_install postgresql

# Database
db_password="$(openssl rand -hex 32)"

runuser -u postgres -- psql <<- 'SQL'
	DO $$
	BEGIN
		IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'bitmagnet') THEN
			CREATE ROLE bitmagnet LOGIN;
		END IF;
	END
	$$;

	SELECT 'CREATE DATABASE bitmagnet OWNER bitmagnet'
	WHERE NOT EXISTS (
		SELECT FROM pg_database WHERE datname = 'bitmagnet'
	)
	\gexec

	ALTER DATABASE bitmagnet OWNER TO bitmagnet;
SQL

runuser -u postgres -- psql -v password="$db_password" <<- 'SQL'
	ALTER ROLE bitmagnet WITH LOGIN PASSWORD :'password';
SQL

cat <<- EOF > /etc/bitmagnet.env
	POSTGRES_HOST=127.0.0.1
	POSTGRES_NAME=bitmagnet
	POSTGRES_USER=bitmagnet
	POSTGRES_PASSWORD=${db_password}
EOF

chmod 0600 /etc/bitmagnet.env
unset db_password

# Application
setup_go
GOBIN=/usr/local/bin go install github.com/bitmagnet-io/bitmagnet@latest

# Configuration
mkdir -p /var/lib/bitmagnet/.config/bitmagnet
chown -R bitmagnet:bitmagnet /var/lib/bitmagnet

cat <<- 'EOF' > /var/lib/bitmagnet/.config/bitmagnet/config.yml
	postgres:
	  host: localhost
	  name: bitmagnet
	  user: bitmagnet
	  password: ""
	tmdb:
	  enabled: false
EOF

chown -R bitmagnet:bitmagnet /var/lib/bitmagnet

# Systemd
cat <<- 'EOF' > /etc/systemd/system/bitmagnet.service
	[Unit]
	Description=bitmagnet
	After=network-online.target postgresql.service
	Wants=network-online.target
	Requires=postgresql.service

	[Service]
	Type=simple
	User=bitmagnet
	Group=bitmagnet
	UMask=0002
	Environment=HOME=/var/lib/bitmagnet
	Environment=XDG_CONFIG_HOME=/var/lib/bitmagnet/.config
	EnvironmentFile=/etc/bitmagnet.env
	WorkingDirectory=/var/lib/bitmagnet
	ExecStart=/usr/local/bin/bitmagnet worker run --all
	Restart=on-failure
	RestartSec=5

	[Install]
	WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now bitmagnet

systemctl daemon-reload
systemctl enable --now bitmagnet

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "bitmagnet" "http://${LOCAL_IP}:3333"
