#!/usr/bin/env bash
cs_script_header "$@"

ct_id 100
ct_network 10.0.0.2/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 2 4
ct_storage
ct_tag test

APP_ARGS=(haproxy)

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
