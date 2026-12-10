#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag infra
ct_resources 1 2 8
var_ctid="405"
var_net="10.0.4.5/8"

# Service accounts
create_service_account apt-cacher-ultra 1204 "apt-cacher-ultra cache daemon"

# Bind mounts
create_bind_mount apt-cacher-ultra \
	guest config /etc/apt-cacher-ultra \
	storage data /var/cache/apt-cacher-ultra

function update_script() { :; }

cs_script_footer
