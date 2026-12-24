#!/usr/bin/env bash
cs_script_header "$@"

ct_id 492
ct_network 10.0.4.92/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 1 2
ct_storage secure-lxc
ct_tag infra ca

var_install="ucm-install"
APP_ARGS=(ucm)
SVC_ARGS=(stunnel pkcs11)
LIB_ARGS=(http ucm ucm-acme)

# Service accounts
create_service_account ucm 1600 "ucm daemon"

# Bind mounts
create_bind_mount ucm \
	secure config /etc/ucm \
	secure data /opt/ucm/data \
	secure logs /var/log/ucm

# Install the existing host bootstrap PSK before the UCM installer runs.
add_file_mount "${CSNG_ROOT}/secret/picohsm/${NSAPP}.psk" "/etc/stunnel/${NSAPP}.psk" ro

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
