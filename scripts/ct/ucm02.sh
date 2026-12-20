#!/usr/bin/env bash
cs_script_header "$@"

ct_id 492
ct_network 10.0.4.92/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 1 2
ct_storage secure
ct_tag infra ca

# Service accounts
create_service_account ucm 1600 "ucm daemon"

# Bind mounts
create_bind_mount ucm \
	secure config /etc/ucm \
	secure data /opt/ucm/data \
	secure logs /var/log/ucm

cs_script_footer

# Install the existing host bootstrap PSK before the UCM installer runs.
PSK_SOURCE="/prox/perf/appdata/vscode/vscode/csng/bootstrap/ucm-intermediate.psk"
PSK_TARGET="/etc/stunnel/ucm-intermediate.psk"
[[ -s "$PSK_SOURCE" ]] || {
	msg_error "Required bootstrap PSK is missing: $PSK_SOURCE"
	exit 1
}

pct exec "$CTID" -- install -d -m 0755 /etc/stunnel
pct push "$CTID" "$PSK_SOURCE" "$PSK_TARGET"
pct exec "$CTID" -- chown root:root "$PSK_TARGET"
pct exec "$CTID" -- chmod 0600 "$PSK_TARGET"
pct exec "$CTID" -- systemctl restart stunnel@pkcs11-proxy.service
pct exec "$CTID" -- systemctl status stunnel@pkcs11-proxy.service --no-pager

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
