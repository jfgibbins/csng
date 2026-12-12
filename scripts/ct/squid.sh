#!/usr/bin/env bash
cs_script_header

# Container
ct_id 403
ct_network 10.0.4.3/8 10.0.0.1
ct_os ubuntu gold
ct_resources 1 2 8
ct_tag infra

# Service accounts
create_service_account proxy 1403 "squid proxy daemon"

# Bind mounts
create_bind_mount proxy \
	guest config /etc/squid \
	storage data /var/spool/squid \
	guest logs /var/log/squid

function update_script() { :; }

cs_script_footer
