#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag bootstrap web-server
ct_resources 2 4 8
var_ctid="690"
var_net="10.0.0.90/8"

# Service accounts
#create_service_account nginx 800 "Nginx service account"

# Bind mounts
create_bind_mount www-data \
	guest config /etc/nginx \
	guest log /var/log/nginx \
	guest ui /usr/local/etc/nginx-ui \
	guest homepage /var/lib/homepage

add_bind_mount \
	"${CSNG_APP_DIR}" /var/www/app,ro=1 \
	"${CSNG_SCRIPTS_DIR}/ct" /var/www/ct,ro=1 \
	"${CSNG_SCRIPTS_DIR}/install" /var/www/install,ro=1

# Bootstrap services
cs_bootstrap nginx

cs_script_footer
msg_ok "Completed successfully!"
