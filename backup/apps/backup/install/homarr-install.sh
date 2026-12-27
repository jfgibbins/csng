#!/usr/bin/env bash
cs_container_header

# Dependencies
apt install -y \
	gettext \
	jq \
	nginx \
	openssl \
	redis-server

# Node.js
NODE_VERSION="$(curl -fsSL https://raw.githubusercontent.com/homarr-labs/homarr/dev/package.json |
	jq -r '.engines.node | split(">=")[1] | split(".")[0]')"
setup_nodejs

# Homarr
fetch_and_deploy_gh_release \
	homarr \
	homarr-labs/homarr \
	prebuild \
	latest \
	/opt/homarr \
	"build-debian-$(arch_resolve).tar.gz"

# better-sqlite3 musl compatibility
mapfile -t MUSL_MODULES < <(
	find /opt/homarr -name better_sqlite3.node \
		-exec grep -aqE 'ld-musl|libc\.musl' {} \; -print
)

if ((${#MUSL_MODULES[@]})); then
	msg_info "Replacing musl better-sqlite3 build"
	BSQ_VERSION="$(jq -r .version /opt/homarr/node_modules/better-sqlite3/package.json)"
	curl_with_retry \
		"https://github.com/WiseLibs/better-sqlite3/releases/download/v${BSQ_VERSION}/better-sqlite3-v${BSQ_VERSION}-node-v$(node -p process.versions.modules)-linux-$(arch_resolve "x64" "arm64").tar.gz" \
		/tmp/better-sqlite3.tar.gz
	tar -xzf /tmp/better-sqlite3.tar.gz -C /tmp build/Release/better_sqlite3.node
	for module in "${MUSL_MODULES[@]}"; do
		cp /tmp/build/Release/better_sqlite3.node "$module"
	done
	rm -rf /tmp/better-sqlite3.tar.gz /tmp/build
	msg_ok "Replaced musl better-sqlite3 build"
fi

# Environment
install -d -o homarr -g homarr -m 0750 /opt/homarr_db
touch /opt/homarr_db/db.sqlite
chown homarr:homarr /opt/homarr_db/db.sqlite

SECRET_ENCRYPTION_KEY="$(openssl rand -hex 32)"

cat << EOF > /opt/homarr.env
DB_DRIVER='better-sqlite3'
DB_DIALECT='sqlite'
SECRET_ENCRYPTION_KEY='${SECRET_ENCRYPTION_KEY}'
DB_URL='/opt/homarr_db/db.sqlite'
TURBO_TELEMETRY_DISABLED=1
AUTH_PROVIDERS='credentials'
NODE_ENV='production'
REDIS_IS_EXTERNAL='true'
EOF

chmod 0600 /opt/homarr.env
chown homarr:homarr /opt/homarr.env

# Application ownership
chown -R homarr:homarr /opt/homarr

# Redis
install -d -o redis -g redis -m 0750 /appdata/redis

chown -R redis:redis /appdata/redis
chmod 0744 /appdata/redis

cp /opt/homarr/redis.conf /etc/redis/redis.conf
sed -i -e '$a\' /etc/redis/redis.conf

grep -q '^bind 127.0.0.1 -::1$' /etc/redis/redis.conf ||
	echo "bind 127.0.0.1 -::1" >> /etc/redis/redis.conf

mkdir -p /etc/systemd/system/redis-server.service.d

cat <<- 'EOF' > /etc/systemd/system/redis-server.service.d/override.conf
	[Service]
	ReadWritePaths=-/appdata/redis -/var/lib/redis -/var/log/redis -/var/run/redis -/etc/redis
EOF

# Nginx template
mkdir -p /etc/nginx/templates
cp /opt/homarr/nginx.conf /etc/nginx/templates/nginx.conf

# Homarr CLI
cat <<- 'EOF' > /usr/bin/homarr
	#!/usr/bin/env bash
	set -a
	source /opt/homarr.env
	set +a
	cd /opt/homarr/apps/cli
	exec node ./cli.cjs "$@"
EOF

chmod 0755 /usr/bin/homarr
chmod +x /opt/homarr/run.sh

# Homarr service
cat <<- 'EOF' > /etc/systemd/system/homarr.service
	[Unit]
	Requires=redis-server.service
	After=redis-server.service
	Description=Homarr Service
	After=network.target

	[Service]
	Type=exec
	WorkingDirectory=/opt/homarr
	EnvironmentFile=-/opt/homarr.env
	ExecStart=/opt/homarr/run.sh

	[Install]
	WantedBy=multi-user.target
EOF

# Enable services
systemctl daemon-reload
systemctl enable -q --now redis-server
systemctl enable -q --now homarr
systemctl disable -q --now nginx

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Homarr" "http://${LOCAL_IP}:7575"
