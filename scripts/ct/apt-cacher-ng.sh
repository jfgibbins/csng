#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag infra
ct_resources 1 2 8
var_ctid="404"
var_net="10.0.4.4/8"

# Service accounts
create_service_account apt-cacher-ng 1203 "apt-cacher-ultra cache daemon"

# Bind mounts
create_bind_mount apt-cacher-ng \
	guest config /etc/apt-cacher-ng \
	storage data /var/cache/apt-cacher-ng \
	guest logs /var/log/apt-cacher-ng

function update_script() { :; }

cs_script_footer
