#!/usr/bin/env bash
cs_container_header

# Dependencies
apt install -y \
	automake \
	build-essential \
	libargtable2-dev \
	libavformat-dev \
	libpq-dev \
	libsdl2-dev \
	libswscale-dev \
	libtool \
	nginx \
	pkg-config \
	procps \
	python3-dev \
	redis-server \
	streamlink \
	vlc-bin \
	vlc-plugin-base \
	ffmpeg \
	autoconf

# PostgreSQL
PG_DB_NAME="dispatcharr_db"
PG_DB_USER="dispatcharr_usr"

setup_deb822_repo \
	"pgdg" \
	"https://apt.postgresql.org/pub/repos/apt/ACCC4CF8.asc" \
	"https://apt.postgresql.org/pub/repos/apt" \
	"resolute-pgdg" \
	"main"

apt update
install_packages_with_retry postgresql-16 postgresql-client-16

systemctl enable --now postgresql redis-server
cache_installed_version postgresql 16

setup_postgresql_db

# Application
fetch_and_deploy_gh_release dispatcharr Dispatcharr/Dispatcharr tarball
UV_PROJECT_DIR=/opt/dispatcharr setup_uv

# Comskip
install -d /opt/Comskip

curl -fsSL https://github.com/erikkaashoek/Comskip/archive/refs/heads/master.tar.gz |
	tar -xz --strip-components=1 -C /opt/Comskip

cd /opt/Comskip

sed -i \
	-e '/#include <libavcodec\/avcodec.h>/a #include <libavcodec/codec_desc.h>' \
	-e '/is->dec_ctx->ticks_per_frame = 1/d' \
	-e 's/is->dec_ctx->ticks_per_frame/(is->dec_ctx->codec_descriptor \&\& (is->dec_ctx->codec_descriptor->props \& AV_CODEC_PROP_FIELDS) ? 2 : 1)/g' \
	mpeg2dec.c

./autogen.sh
./configure
make -j"$(nproc)"
make install

# Application ownership
chown -R dispatcharr:dispatcharr /opt/dispatcharr

# Python dependencies
install -d -o dispatcharr -g dispatcharr -m 0750 \
	/opt/dispatcharr/.cache/uv \
	/opt/dispatcharr/.cache/npm

runuser -u dispatcharr -- env \
	HOME=/opt/dispatcharr \
	UV_CACHE_DIR=/opt/dispatcharr/.cache/uv \
	UV_PYTHON_DOWNLOADS=never \
	bash -c '
		set -e
		cd /opt/dispatcharr
		uv venv --clear --python /usr/bin/python3
		uv sync --python /usr/bin/python3
		uv pip install --python .venv/bin/python uwsgi gevent celery redis daphne
	'

# Application data
install -d -o dispatcharr -g dispatcharr -m 0755 \
	/data/backups \
	/data/db \
	/data/epgs \
	/data/logos \
	/data/logs \
	/data/m3us \
	/data/plugins \
	/data/recordings \
	/data/scripts \
	/data/uploads/epgs \
	/data/uploads/m3us \
	/opt/dispatcharr/logo_cache \
	/opt/dispatcharr/media

# Database configuration
DJANGO_SECRET="$(openssl rand -hex 32)"

cat << EOF > /opt/dispatcharr/.env
DATABASE_URL=postgresql://${PG_DB_USER}:${PG_DB_PASS}@localhost:5432/${PG_DB_NAME}
POSTGRES_DB=${PG_DB_NAME}
POSTGRES_USER=${PG_DB_USER}
POSTGRES_PASSWORD=${PG_DB_PASS}
POSTGRES_HOST=localhost
CELERY_BROKER_URL=redis://localhost:6379/0
DJANGO_SECRET_KEY=${DJANGO_SECRET}
EOF

chmod 0600 /opt/dispatcharr/.env
chown dispatcharr:dispatcharr /opt/dispatcharr/.env

# Django
runuser -u dispatcharr -- env \
	HOME=/opt/dispatcharr \
	bash -c '
		set -e
		cd /opt/dispatcharr
		set -a
		source .env
		set +a
		.venv/bin/python manage.py migrate --noinput
	'

# Frontend
cd /opt/dispatcharr/frontend

node -e "const p=require('./package.json');p.overrides=p.overrides||{};p.overrides['webworkify-webpack']='2.1.3';require('fs').writeFileSync('package.json',JSON.stringify(p,null,2));"

rm -f package-lock.json

runuser -u dispatcharr -- env \
	HOME=/opt/dispatcharr \
	NPM_CONFIG_CACHE=/opt/dispatcharr/.cache/npm \
	npm install --no-audit --progress=false

runuser -u dispatcharr -- env \
	HOME=/opt/dispatcharr \
	NPM_CONFIG_CACHE=/opt/dispatcharr/.cache/npm \
	npm run build

# Django static files
runuser -u dispatcharr -- env \
	HOME=/opt/dispatcharr \
	bash -c '
		set -e
		cd /opt/dispatcharr
		set -a
		source .env
		set +a
		.venv/bin/python manage.py collectstatic --noinput
	'

# Application ownership
chown -R dispatcharr:dispatcharr /data /opt/dispatcharr

ln -sfn /usr/bin/ffmpeg /opt/dispatcharr/.venv/bin/ffmpeg

# Nginx
cat <<- 'EOF' > /etc/nginx/sites-available/dispatcharr.conf
	map $http_x_forwarded_proto $real_forwarded_proto {
		""      $scheme;
		default $http_x_forwarded_proto;
	}

	map $http_x_forwarded_port $real_forwarded_port {
		""      $server_port;
		default $http_x_forwarded_port;
	}

	server {
		listen 9191;
		server_name _;
		client_max_body_size 100M;

		location /assets/ {
			alias /opt/dispatcharr/frontend/dist/assets/;
			expires 30d;
			add_header Cache-Control "public, immutable";

			types {
				text/javascript js;
				text/css css;
				image/png png;
				image/svg+xml svg svgz;
				font/woff2 woff2;
				font/woff woff;
				font/ttf ttf;
			}
		}

		location /static/ {
			alias /opt/dispatcharr/static/;
			expires 30d;
			add_header Cache-Control "public, immutable";
		}

		location /media/ {
			alias /opt/dispatcharr/media/;
		}

		location /ws/ {
			proxy_pass http://127.0.0.1:8001;
			proxy_http_version 1.1;
			proxy_set_header Upgrade $http_upgrade;
			proxy_set_header Connection "Upgrade";
			proxy_set_header Host $host;
			proxy_set_header X-Real-IP $remote_addr;
			proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
			proxy_set_header X-Forwarded-Proto $real_forwarded_proto;
		}

		location / {
			proxy_set_header Host $host;
			proxy_set_header X-Real-IP $remote_addr;
			proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
			proxy_set_header X-Forwarded-Proto $real_forwarded_proto;
			proxy_set_header X-Forwarded-Port $real_forwarded_port;
			proxy_pass http://127.0.0.1:5656;
		}
	}
EOF

ln -sfn /etc/nginx/sites-available/dispatcharr.conf /etc/nginx/sites-enabled/dispatcharr.conf
rm -f /etc/nginx/sites-enabled/default
nginx -t

systemctl reload nginx

# uWSGI
cat <<- 'EOF' > /opt/dispatcharr/uwsgi.ini
	[uwsgi]
	chdir = /opt/dispatcharr
	module = dispatcharr.wsgi:application
	virtualenv = /opt/dispatcharr/.venv
	master = true
	workers = 4
	http = 127.0.0.1:5656
	http-keepalive = 1
	http-timeout = 600
	socket-timeout = 600
	buffer-size = 65536
	post-buffering = 4096
	lazy-apps = true
	thunder-lock = true
	die-on-term = true
	vacuum = true
	gevent = 400
	gevent-early-monkey-patch = true
	import = dispatcharr.gevent_patch
EOF

# Service launchers
cat <<- 'EOF' > /opt/dispatcharr/start-celery.sh
	#!/usr/bin/env bash
	cd /opt/dispatcharr
	set -a
	source .env
	set +a
	exec .venv/bin/celery -A dispatcharr worker -l info -Q celery,plugins -n default@%h --autoscale="${CELERY_MAX_WORKERS:-6},${CELERY_MIN_WORKERS:-1}"
EOF

cat <<- 'EOF' > /opt/dispatcharr/start-celery-dvr.sh
	#!/usr/bin/env bash
	cd /opt/dispatcharr
	set -a
	source .env
	set +a
	exec .venv/bin/celery -A dispatcharr worker -l info -Q dvr -n dvr@%h --pool=threads --concurrency=20
EOF

cat <<- 'EOF' > /opt/dispatcharr/start-celerybeat.sh
	#!/usr/bin/env bash
	cd /opt/dispatcharr
	set -a
	source .env
	set +a
	exec .venv/bin/celery -A dispatcharr beat -l info
EOF

cat <<- 'EOF' > /opt/dispatcharr/start-daphne.sh
	#!/usr/bin/env bash
	cd /opt/dispatcharr
	set -a
	source .env
	set +a
	exec .venv/bin/daphne -b 127.0.0.1 -p 8001 dispatcharr.asgi:application
EOF

chmod 0755 \
	/opt/dispatcharr/start-celery.sh \
	/opt/dispatcharr/start-celery-dvr.sh \
	/opt/dispatcharr/start-celerybeat.sh \
	/opt/dispatcharr/start-daphne.sh

# Dispatcharr web service
cat <<- 'EOF' > /etc/systemd/system/dispatcharr.service
	[Unit]
	Description=Dispatcharr Web Server
	After=network-online.target postgresql.service redis-server.service
	Requires=postgresql.service redis-server.service

	[Service]
	Type=simple
	User=dispatcharr
	Group=dispatcharr
	WorkingDirectory=/opt/dispatcharr
	EnvironmentFile=/opt/dispatcharr/.env
	Environment=PATH=/opt/dispatcharr/.venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
	ExecStartPre=/usr/bin/bash -c 'until pg_isready -h localhost -U dispatcharr_usr; do sleep 1; done'
	ExecStart=/opt/dispatcharr/.venv/bin/uwsgi --ini /opt/dispatcharr/uwsgi.ini
	Restart=on-failure
	RestartSec=10

	[Install]
	WantedBy=multi-user.target
EOF

# Celery worker
cat <<- 'EOF' > /etc/systemd/system/dispatcharr-celery.service
	[Unit]
	Description=Dispatcharr Celery Worker
	After=network-online.target redis-server.service
	Requires=dispatcharr.service

	[Service]
	Type=simple
	User=dispatcharr
	Group=dispatcharr
	WorkingDirectory=/opt/dispatcharr
	EnvironmentFile=/opt/dispatcharr/.env
	Environment=PATH=/opt/dispatcharr/.venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
	ExecStart=/opt/dispatcharr/start-celery.sh
	Restart=on-failure
	RestartSec=10

	[Install]
	WantedBy=multi-user.target
EOF

# Celery DVR worker
cat <<- 'EOF' > /etc/systemd/system/dispatcharr-celery-dvr.service
	[Unit]
	Description=Dispatcharr Celery DVR Worker
	After=network-online.target redis-server.service
	Requires=dispatcharr.service

	[Service]
	Type=simple
	User=dispatcharr
	Group=dispatcharr
	WorkingDirectory=/opt/dispatcharr
	EnvironmentFile=/opt/dispatcharr/.env
	Environment=PATH=/opt/dispatcharr/.venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
	ExecStart=/opt/dispatcharr/start-celery-dvr.sh
	Restart=on-failure
	RestartSec=10

	[Install]
	WantedBy=multi-user.target
EOF

# Celery beat
cat <<- 'EOF' > /etc/systemd/system/dispatcharr-celerybeat.service
	[Unit]
	Description=Dispatcharr Celery Beat Scheduler
	After=network-online.target redis-server.service
	Requires=dispatcharr.service

	[Service]
	Type=simple
	User=dispatcharr
	Group=dispatcharr
	WorkingDirectory=/opt/dispatcharr
	EnvironmentFile=/opt/dispatcharr/.env
	Environment=PATH=/opt/dispatcharr/.venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
	ExecStart=/opt/dispatcharr/start-celerybeat.sh
	Restart=on-failure
	RestartSec=10

	[Install]
	WantedBy=multi-user.target
EOF

# Daphne WebSocket service
cat <<- 'EOF' > /etc/systemd/system/dispatcharr-daphne.service
	[Unit]
	Description=Dispatcharr WebSocket Server
	After=network-online.target
	Requires=dispatcharr.service

	[Service]
	Type=simple
	User=dispatcharr
	Group=dispatcharr
	WorkingDirectory=/opt/dispatcharr
	EnvironmentFile=/opt/dispatcharr/.env
	Environment=PATH=/opt/dispatcharr/.venv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin
	ExecStart=/opt/dispatcharr/start-daphne.sh
	Restart=on-failure
	RestartSec=10

	[Install]
	WantedBy=multi-user.target
EOF

# Enable services
systemctl daemon-reload

systemctl enable --now \
	nginx \
	dispatcharr \
	dispatcharr-celery \
	dispatcharr-celery-dvr \
	dispatcharr-celerybeat \
	dispatcharr-daphne

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Dispatcharr" "http://${LOCAL_IP}:9191"
