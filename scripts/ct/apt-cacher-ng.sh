#!/usr/bin/env bash
cs_script_header

# Container
ct_id 404
ct_network 10.0.4.4/8 10.0.0.1
ct_os ubuntu gold
ct_resources 1 2 8
ct_tag infra

# Service accounts
create_service_account apt-cacher-ng 1404 "apt-cacher-ultra cache daemon"

# Bind mounts
create_bind_mount apt-cacher-ng \
	guest config /etc/apt-cacher-ng \
	storage data /var/cache/apt-cacher-ng \
	guest logs /var/log/apt-cacher-ng

function update_script() { :; }

cs_script_footer
