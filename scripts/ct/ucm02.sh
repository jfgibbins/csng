#!/usr/bin/env bash
cs_script_header "$@"

ct_id 492
ct_network 10.0.4.92/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 1 2
ct_storage secure-lxc
ct_tag infra ca

# Service accounts
create_service_account ucm 1600 "ucm daemon"

# Bind mounts
create_bind_mount ucm \
	secure config /etc/ucm \
	secure data /opt/ucm/data \
	secure logs /var/log/ucm

# Install the existing host bootstrap PSK before the UCM installer runs.
PSK_SOURCE="${CSNG_ROOT}/secret/picohsm/ucm-intermediate.psk"
PSK_TARGET="/etc/stunnel/ucm-intermediate.psk"
[[ -s "$PSK_SOURCE" ]] || {
	msg_error "Required bootstrap PSK is missing: $PSK_SOURCE"
	exit 1
}
#add_file "$PSK_SOURCE" "$PSK_TARGET" 0600 0 0
add_file_mount "$PSK_SOURCE" "$PSK_TARGET" ro

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
