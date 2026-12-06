#!/usr/bin/env bash
cs_container_header

# Service account home
install -d -o nntmux -g nntmux -m 0750 /home/nntmux

# Dependencies
pkg_install \
	composer \
	cron \
	ffmpeg \
	git \
	lame \
	mariadb-server \
	mariadb-client \
	mediainfo \
	nginx \
	php8.5-bcmath \
	php8.5-cli \
	php8.5-curl \
	php8.5-fpm \
	php8.5-gd \
	php8.5-imagick \
	php8.5-intl \
	php8.5-mbstring \
	php8.5-mysql \
	php8.5-redis \
	php8.5-xml \
	php8.5-zip \
	redis-server \
	supervisor \
	tmux \
	unrar \
	unzip

# Node.js
NODE_VERSION="24" setup_nodejs

# ManticoreSearch
curl -fsSLo /tmp/manticore-repo.noarch.deb \
	https://repo.manticoresearch.com/manticore-repo.noarch.deb
apt install -y /tmp/manticore-repo.noarch.deb
rm -f /tmp/manticore-repo.noarch.deb
apt update
pkg_install manticore

# Services
systemctl enable --now \
	cron \
	mariadb \
	manticore \
	nginx \
	php8.5-fpm \
	redis-server \
	supervisor

# Database
db_password="$(openssl rand -hex 32)"
admin_password="$(openssl rand -hex 24)"

mariadb <<- SQL
	CREATE DATABASE IF NOT EXISTS nntmux
		CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
	CREATE USER IF NOT EXISTS 'nntmux'@'127.0.0.1'
		IDENTIFIED BY '${db_password}';
	ALTER USER 'nntmux'@'127.0.0.1'
		IDENTIFIED BY '${db_password}';
	GRANT ALL PRIVILEGES ON nntmux.* TO 'nntmux'@'127.0.0.1';
	FLUSH PRIVILEGES;
SQL

# Application
install -d -o nntmux -g www-data -m 0755 /var/www/nntmux
runuser -u nntmux -- git clone --depth 1 \
	https://github.com/NNTmux/newznab-tmux.git /var/www/nntmux

cd /var/www/nntmux

cp .env.example .env
chmod 0600 .env

env_set() {
	if grep -q "^${1}=" .env; then
		sed -i "s|^${1}=.*|${1}=${2}|" .env
	else
		printf '%s=%s\n' "$1" "$2" >> .env
	fi
}

# Configuration
env_set APP_NAME NNTmux
env_set APP_ENV production
env_set APP_DEBUG false
env_set APP_URL "http://${LOCAL_IP}"
env_set APP_TIMEZONE UTC

env_set DB_CONNECTION mariadb
env_set DB_HOST 127.0.0.1
env_set DB_PORT 3306
env_set DB_DATABASE nntmux
env_set DB_USERNAME nntmux
env_set DB_PASSWORD "$db_password"

env_set ADMIN_USER "$CSNG_ADMIN_USERNAME"
env_set ADMIN_EMAIL "$CSNG_ADMIN_EMAIL"
env_set ADMIN_PASS "$CSNG_ADMIN_LONG_PASSWORD"

env_set SEARCH_DRIVER manticore
env_set MANTICORESEARCH_HOST 127.0.0.1
env_set MANTICORESEARCH_PORT 9308
env_set MANTICORESEARCH_SCHEME http

env_set REDIS_HOST 127.0.0.1
env_set REDIS_PORT 6379
env_set REDIS_CLIENT phpredis
env_set CACHE_STORE failover_redis_file
env_set SESSION_DRIVER redis
env_set SESSION_SECURE_COOKIE false
env_set QUEUE_CONNECTION redis
env_set HORIZON_QUEUES api-audit,default,emails,incidents

env_set NNTP_SERVER ""
env_set NNTP_PORT 563
env_set NNTP_SSLENABLED true
env_set NNTP_USERNAME ""
env_set NNTP_PASSWORD ""
env_set NNTP_CONNECTIONS 1

env_set PATH_TO_NZBS /var/lib/nntmux/nzb/
env_set COVERS_PATH /var/lib/nntmux/covers/
env_set TEMP_UNRAR_PATH /var/lib/nntmux/tmp/unrar/
env_set TEMP_UNZIP_PATH /var/lib/nntmux/tmp/unzip/

# Remove the unused example Composer authentication placeholder
sed -i '/^COMPOSER_AUTH=/d' .env

# Persistent storage
install -d -o nntmux -g www-data -m 2775 \
	/var/lib/nntmux/nzb \
	/var/lib/nntmux/covers \
	/var/lib/nntmux/tmp/unrar \
	/var/lib/nntmux/tmp/unzip

usermod -aG www-data nntmux

# Application environment permissions
chown nntmux:www-data .env
chmod 0640 .env

# PHP dependencies
runuser -u nntmux -- composer install \
	--no-dev \
	--optimize-autoloader

runuser -u nntmux -- composer check-platform-reqs --no-dev

# Application key
runuser -u nntmux -- php artisan key:generate

# Writable application directories
install -d -o nntmux -g www-data -m 2775 \
	storage \
	storage/app/public \
	storage/framework/cache/data \
	storage/framework/sessions \
	storage/framework/views \
	storage/logs \
	bootstrap/cache \
	_install

chgrp -R www-data storage bootstrap/cache
find storage bootstrap/cache -type d -exec chmod 2775 {} +
find storage bootstrap/cache -type f -exec chmod 0664 {} +

# Initial database and search indexes
runuser -u nntmux -- php artisan nntmux:deploy-init

# Frontend
runuser -u nntmux -- npm ci
runuser -u nntmux -- npm run build
runuser -u nntmux -- composer run production-optimize

# Permissions
chown -R nntmux:www-data /var/www/nntmux
chown -R nntmux:www-data /var/lib/nntmux
chmod 0640 .env

# Nginx
cat <<- 'EOF' > /etc/nginx/sites-available/nntmux
	server {
		listen 80 default_server;
		listen [::]:80 default_server;

		server_name _;
		root /var/www/nntmux/public;
		index index.php;

		client_max_body_size 100m;

		location / {
			try_files $uri $uri/ /index.php?$query_string;
		}

		location ~ \.php$ {
			include snippets/fastcgi-php.conf;
			fastcgi_pass unix:/run/php/php8.5-fpm.sock;
		}

		location ~ /\.(?!well-known).* {
			deny all;
		}
	}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sfn /etc/nginx/sites-available/nntmux \
	/etc/nginx/sites-enabled/nntmux

nginx -t
systemctl reload nginx

# Horizon
cat <<- 'EOF' > /etc/supervisor/conf.d/nntmux-horizon.conf
	[program:nntmux-horizon]
	process_name=%(program_name)s
	command=/usr/bin/php /var/www/nntmux/artisan horizon
	directory=/var/www/nntmux
	user=nntmux
	autostart=true
	autorestart=true
	redirect_stderr=true
	stdout_logfile=/var/www/nntmux/storage/logs/horizon.log
	stopwaitsecs=3600
EOF

supervisorctl reread
supervisorctl update

# Scheduler
cat <<- 'EOF' > /etc/cron.d/nntmux
	* * * * * nntmux cd /var/www/nntmux && /usr/bin/php artisan schedule:run >> /dev/null 2>&1
EOF

chmod 0644 /etc/cron.d/nntmux
systemctl restart cron

cs_container_footer

msg_custom "🔐" "${GN}" "NNTmux administrator credentials"
msg_custom "👤" "${BL}" "Username: admin"
msg_custom "🔑" "${BL}" "Password: ${admin_password}"
msg_custom "🌐" "${BL}" "URL: http://${LOCAL_IP}"
