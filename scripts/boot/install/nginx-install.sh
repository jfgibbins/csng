#!/usr/bin/env bash
cs_container_header

# ============================================================================
# CSNG BOOTSTRAP GATEWAY
# Native NGINX + NGINX UI + Homepage
# ============================================================================

WWW_DIR="/var/www"
NGINX_UI_DIR="/opt/nginx-ui"
HOMEPAGE_DIR="/opt/homepage"
HOMEPAGE_CONFIG="/var/lib/homepage"

# ============================================================================
# HELPERS
# ============================================================================

# Create persistent configuration only once.
# Existing files are deliberately preserved on rebuild.
write_once() {
	local file="$1"

	if [[ -e "$file" ]]; then
		cat > /dev/null
	else
		install -d "$(dirname "$file")"
		cat > "$file"
	fi
}

# ============================================================================
# PACKAGES
# ============================================================================

pkg_install nginx git curl ca-certificates openssl apache2-utils

# ============================================================================
# NGINX UI
# ============================================================================

fetch_and_deploy_gh_release \
	"nginx-ui" \
	"0xJacky/nginx-ui" \
	"prebuild" \
	"latest" \
	"$NGINX_UI_DIR" \
	"nginx-ui-linux-$(arch_resolve "64" "arm64-v8a").tar.gz"

install -m 755 \
	"${NGINX_UI_DIR}/nginx-ui" \
	/usr/local/bin/nginx-ui

install -d -m 755 /usr/local/etc/nginx-ui

write_once /usr/local/etc/nginx-ui/app.ini << 'INI'
[app]
PageSize = 10

[server]
Host = 127.0.0.1
Port = 9000
RunMode = release

[cert]
HTTPChallengePort = 9180

[terminal]
StartCmd = login
INI

cat > /etc/systemd/system/nginx-ui.service << 'UNIT'
[Unit]
Description=NGINX UI
Documentation=https://nginxui.com
After=network.target nginx.service
Requires=nginx.service

[Service]
Type=simple
ExecStart=/usr/local/bin/nginx-ui --config /usr/local/etc/nginx-ui/app.ini
RuntimeDirectory=nginx-ui
WorkingDirectory=/var/run/nginx-ui
Restart=on-failure
TimeoutStopSec=5
KillMode=mixed

[Install]
WantedBy=multi-user.target
UNIT

# ============================================================================
# HOMEPAGE
# ============================================================================

NODE_MODULE="pnpm@^10" setup_nodejs

command -v pnpm > /dev/null || {
	echo "ERROR: pnpm is unavailable."
	exit 1
}

PNPM_BIN="$(command -v pnpm)"

if [[ ! -d "${HOMEPAGE_DIR}/.git" ]]; then
	rm -rf "$HOMEPAGE_DIR"
	git clone -q https://github.com/gethomepage/homepage.git "$HOMEPAGE_DIR"
fi

# Persistent configuration lives on the host-backed /var/lib/homepage mount.
install -d -o www-data -g www-data -m 755 "$HOMEPAGE_CONFIG"

if [[ ! -L "${HOMEPAGE_DIR}/config" ]]; then
	rm -rf "${HOMEPAGE_DIR}/config"
	ln -s "$HOMEPAGE_CONFIG" "${HOMEPAGE_DIR}/config"
fi

# Seed Homepage only when its persistent configuration is empty.
if [[ -z "$(find "$HOMEPAGE_CONFIG" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
	cp -a "${HOMEPAGE_DIR}/src/skeleton/." "$HOMEPAGE_CONFIG/"

	write_once "${HOMEPAGE_CONFIG}/settings.yaml" << 'YAML'
title: CSNG Gateway
theme: dark
color: slate
headerStyle: clean
hideVersion: true
YAML

	write_once "${HOMEPAGE_CONFIG}/services.yaml" << 'YAML'
- Bootstrap:
    - NGINX UI:
        href: http://nginx.gw
        description: NGINX management
        icon: nginx.png

    - Consul:
        href: http://consul.gw
        description: Service discovery
        icon: consul.png

    - OpenBao:
        href: https://openbao.gw
        description: Secrets management
        icon: openbao.png

- Virtualization:
    - Proxmox HTPC:
        href: http://pve.gw
        description: Proxmox VE
        icon: proxmox.png

- CSNG:
    - CSNG Files:
        href: http://csng.gw/
        description: Published CSNG repository
        icon: mdi-folder-network
YAML

	write_once "${HOMEPAGE_CONFIG}/widgets.yaml" << 'YAML'
- greeting:
    text_size: xl
    text: CSNG Gateway

- datetime:
    text_size: md
    format:
      dateStyle: full
      timeStyle: short
      hour12: true
YAML
fi

# Reconcile existing persistent Homepage services.
# Remove the retired SCOPE/NocoDB entry and update repository/OpenBao URLs.
SERVICES_FILE="${HOMEPAGE_CONFIG}/services.yaml"

if [[ -f "$SERVICES_FILE" ]]; then
	SERVICES_TMP="$(mktemp "${HOMEPAGE_CONFIG}/.services.yaml.XXXXXX")"

	awk '
		/^    - (SCOPE|NocoDB):[[:space:]]*$/ {
			skip = 1
			next
		}

		skip && (/^    - / || /^- /) {
			skip = 0
		}

		!skip {
			gsub(/href: http:\/\/openbao\.gw/, "href: https://openbao.gw")
			gsub(/href: http:\/\/cs\.gw\/files\//, "href: http://csng.gw/")
			gsub(/href: http:\/\/cs\.gw\/ct\//, "href: http://csng.gw/ct/")
			gsub(/href: http:\/\/cs\.gw\/ct$/, "href: http://csng.gw/ct/")
			print
		}
	' "$SERVICES_FILE" > "$SERVICES_TMP"

	chmod --reference="$SERVICES_FILE" "$SERVICES_TMP"
	chown --reference="$SERVICES_FILE" "$SERVICES_TMP"
	mv -f "$SERVICES_TMP" "$SERVICES_FILE"
fi

# Build Homepage.
cd "$HOMEPAGE_DIR"

$PNPM_BIN install --frozen-lockfile > /dev/null
NEXT_TELEMETRY_DISABLED=1 $PNPM_BIN build > /dev/null

chown -R www-data:www-data "$HOMEPAGE_DIR"
chown -R www-data:www-data "$HOMEPAGE_CONFIG"

cat > /etc/systemd/system/homepage.service << UNIT
[Unit]
Description=Homepage Dashboard
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=${HOMEPAGE_DIR}
Environment=NODE_ENV=production
Environment=HOMEPAGE_ALLOWED_HOSTS=cs.gw
Environment=LOG_TARGETS=stdout
ExecStart=${PNPM_BIN} start
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

# ============================================================================
# NGINX CONFIGURATION
# ============================================================================

install -d -m 755 \
	/etc/nginx/sites-available \
	/etc/nginx/sites-enabled \
	/etc/nginx/snippets \
	/etc/nginx/conf.d

# Shared WebSocket / proxy configuration.
cat > /etc/nginx/conf.d/proxy.conf << 'NGINX'
map $http_upgrade $connection_upgrade {
	default upgrade;
	''      close;
}
NGINX

cat > /etc/nginx/snippets/proxy-headers.conf << 'NGINX'
proxy_http_version 1.1;

proxy_set_header Host              $host;
proxy_set_header X-Real-IP         $remote_addr;
proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header X-Forwarded-Host  $host;

proxy_set_header Upgrade    $http_upgrade;
proxy_set_header Connection $connection_upgrade;

proxy_read_timeout 3600s;
proxy_send_timeout 3600s;
NGINX

# ============================================================================
# OPENBAO GATEWAY TLS CERTIFICATE
# ============================================================================

OPENBAO_TLS_DIR="/etc/nginx/ssl"
OPENBAO_TLS_CERT="${OPENBAO_TLS_DIR}/openbao.gw.crt"
OPENBAO_TLS_KEY="${OPENBAO_TLS_DIR}/openbao.gw.key"

install -d -m 700 "$OPENBAO_TLS_DIR"

# Create a self-signed certificate for the browser-facing gateway hostname.
# Preserve the existing certificate and key on subsequent runs.
if [[ ! -s "$OPENBAO_TLS_CERT" || ! -s "$OPENBAO_TLS_KEY" ]]; then
	echo "==> Generating OpenBao gateway TLS certificate"

	openssl req -x509 -nodes -newkey rsa:3072 \
		-sha256 \
		-days 825 \
		-keyout "$OPENBAO_TLS_KEY" \
		-out "$OPENBAO_TLS_CERT" \
		-subj "/CN=openbao.gw" \
		-addext "subjectAltName=DNS:openbao.gw" \
		-addext "basicConstraints=critical,CA:FALSE" \
		-addext "keyUsage=critical,digitalSignature,keyEncipherment" \
		-addext "extendedKeyUsage=serverAuth"
fi

chmod 600 "$OPENBAO_TLS_KEY"
chmod 644 "$OPENBAO_TLS_CERT"

# ============================================================================
# NGINX VIRTUAL HOSTS
# ============================================================================

# Homepage dashboard.
cat > /etc/nginx/sites-available/cs.gw << 'NGINX'
server {
	listen 80 default_server;
	server_name cs.gw;

	server_tokens off;

	location / {
		proxy_pass http://127.0.0.1:3000;
		include snippets/proxy-headers.conf;
	}

	location ~ /\. {
		deny all;
	}
}
NGINX

# CSNG published repository.
# /install is a symlink to ct/install in the published document root.

cat > /etc/nginx/sites-available/csng.gw << 'NGINX'
server {
	listen 80;
	server_name csng.gw;

	root /var/www;
	index index.html;

	server_tokens off;

	location ^~ /app/ {
		limit_except GET HEAD {
			deny all;
		}

		autoindex on;
		autoindex_format json;
		autoindex_exact_size off;
		autoindex_localtime on;
	}

	location / {
		limit_except GET HEAD {
			deny all;
		}

		autoindex on;
		autoindex_exact_size off;
		autoindex_localtime on;

		try_files $uri $uri/ =404;
	}

	location ~ /\. {
		deny all;
	}
}
NGINX

# NGINX UI.
cat > /etc/nginx/sites-available/nginx.gw << 'NGINX'
server {
	listen 80;
	server_name nginx.gw;

	location / {
		proxy_pass http://127.0.0.1:9000;
		include snippets/proxy-headers.conf;
	}
}
NGINX

# Consul.
cat > /etc/nginx/sites-available/consul.gw << 'NGINX'
server {
	listen 80;
	server_name consul.gw;

	location / {
		proxy_pass http://10.0.0.92:8500;
		include snippets/proxy-headers.conf;
	}
}
NGINX

# OpenBao.
cat > /etc/nginx/sites-available/openbao.gw << 'NGINX'
server {
	listen 80;
	server_name openbao.gw;

	return 301 https://$host$request_uri;
}

server {
	listen 443 ssl;
	server_name openbao.gw;

	ssl_certificate     /etc/nginx/ssl/openbao.gw.crt;
	ssl_certificate_key /etc/nginx/ssl/openbao.gw.key;

	ssl_protocols TLSv1.2 TLSv1.3;

	location / {
		proxy_pass https://10.0.0.93:8200;

		# OpenBao uses its own certificate, which is not signed by
		# a CA trusted by this NGINX gateway.
		proxy_ssl_verify off;

		include snippets/proxy-headers.conf;
	}
}
NGINX

# Proxmox VE.
cat > /etc/nginx/sites-available/pve.gw << 'NGINX'
server {
	listen 80;
	server_name pve.gw;

	location / {
		proxy_pass https://10.0.0.50:8006;

		proxy_ssl_verify off;

		proxy_buffering off;
		proxy_request_buffering off;

		include snippets/proxy-headers.conf;
	}
}
NGINX

# ============================================================================
# ENABLE NGINX SITES
# ============================================================================

# Remove the stock default site. Homepage remains the default server.
rm -f /etc/nginx/sites-enabled/default

for site in \
	cs.gw \
	csng.gw \
	nginx.gw \
	consul.gw \
	openbao.gw \
	pve.gw; do
	ln -sfn "../sites-available/${site}" \
		"/etc/nginx/sites-enabled/${site}"
done

# Remove the retired NocoDB virtual host and any previous enabled link.
rm -f \
	/etc/nginx/sites-enabled/nocodb.gw \
	/etc/nginx/sites-available/nocodb.gw

# ============================================================================
# VALIDATION AND SERVICES
# ============================================================================

nginx -t > /dev/null

systemctl daemon-reload

systemctl enable -q nginx
systemctl restart nginx > /dev/null

if ! systemctl is-active --quiet nginx; then
	echo "ERROR: NGINX failed to start."
	systemctl status nginx --no-pager || true
	exit 1
fi

systemctl enable -q --now nginx-ui
systemctl enable -q --now homepage

if ! systemctl is-active --quiet nginx-ui; then
	echo "ERROR: NGINX UI failed to start."
	systemctl status nginx-ui --no-pager || true
	exit 1
fi

if ! systemctl is-active --quiet homepage; then
	echo "ERROR: Homepage failed to start."
	systemctl status homepage --no-pager || true
	exit 1
fi

# Capture first-run setup token before it expires.
NGINX_UI_TOKEN_FILE="/usr/local/etc/nginx-ui/.install_secret"
NGINX_UI_TOKEN=""

for attempt in {1..10}; do
	if [[ -s "$NGINX_UI_TOKEN_FILE" ]]; then
		NGINX_UI_TOKEN="$(< "$NGINX_UI_TOKEN_FILE")"
		break
	fi

	sleep 1
done

# ============================================================================
# FINALIZATION
# ============================================================================

motd_ssh
customize
cleanup_lxc

msg_ok "Completed successfully!"

msg_separator

echo "Homepage:   http://cs.gw"
echo "CSNG:       http://csng.gw/"
echo "CT files:   http://csng.gw/ct/"
echo "Installers: http://csng.gw/install/"
echo "Libraries:  http://csng.gw/lib/"
echo "NGINX UI:   http://nginx.gw"

if [[ -n "$NGINX_UI_TOKEN" ]]; then
	echo
	echo "NGINX UI FIRST-RUN TOKEN:"
	echo "$NGINX_UI_TOKEN"
	echo "Valid for 10 minutes after first startup."
else
	echo "NGINX UI token: Not present (already initialized or setup window expired)."
fi

echo
echo "Consul:      http://consul.gw"
echo "OpenBao:     https://openbao.gw"
echo "Proxmox:     http://pve.gw"

msg_separator
