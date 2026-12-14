#!/usr/bin/env bash
cs_script_header "$@"

ct_id 491
ct_network 10.0.4.91/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 1 2
ct_storage
ct_tag infra ca

# Service accounts
create_service_account ucm 1600 "ucm daemon"

# Bind mounts
create_bind_mount ucm \
	guest config /etc/ucm \
	storage data /opt/ucm/data \
	guest logs /var/log/ucm

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
