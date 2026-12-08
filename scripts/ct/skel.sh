#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag skeleton
ct_resources 2 4 8
var_ctid="405"
var_net="10.0.4.5/8"

# Service accounts
#create_service_account nginx 800 "Nginx service account"

# Bind mounts
# create_bind_mount www-data \
# 	guest homepage /var/lib/homepage

# add_bind_mount \
# 	"${CSNG_SCRIPTS_DIR}/install" /var/www/install,ro=1

# Bootstrap services
# cs_bootstrap skel

function update_script() { :; }

cs_script_footer
