#!/usr/bin/env bash
cs_script_header

# Container
ct_id 405
ct_network 10.0.4.5/8 10.0.0.1
ct_os ubuntu gold
ct_resources 1 2 8
ct_tag infra

# Service accounts
create_service_account apt-cacher-ultra 1405 "apt-cacher-ultra cache daemon"

# Bind mounts
create_bind_mount apt-cacher-ultra \
	guest config /etc/apt-cacher-ultra \
	storage data /var/cache/apt-cacher-ultra

function update_script() { :; }

cs_script_footer
